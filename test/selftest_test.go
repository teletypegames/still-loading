// The self-test of still-loading-core: test/main.asm (the rules, without a machine around
// them) is assembled with ACME, and its selftest routine runs on an emulated 6502. The
// careful bot plays the years of core/gen/selftest.asm; every state has to equal the one
// the Go rule book (tools/sl) wrote there.
package test

import (
	"bufio"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"testing"

	"github.com/beevik/go6502/cpu"

	"stillloading/sl/sim"
)

const (
	sentinel = 0xfff0      // the return address of selftest: reaching it ends the run
	maxSteps = 500_000_000 // more than the self-test needs: it hangs
)

// firstAccent is the screen code of the first of the accents (tools/sl/pack.go).
const firstAccent = 0x5b

var accents = []rune("áéíóöőúüűÁÉÍÓÖŐÚÜŰ")

var symbolLine = regexp.MustCompile(`^\s*(\w+)\s*=\s*\$([0-9a-f]+)`)

// acme assembles a source from the repo's root; it returns the file's bytes and ACME's symbols.
func acme(t *testing.T, source string, defines ...string) ([]byte, map[string]uint16) {
	t.Helper()
	directory := t.TempDir()
	programPath, listPath := filepath.Join(directory, "test.prg"), filepath.Join(directory, "sym.txt")
	game := t.TempDir() // core/rules.asm names its files as a game sees them
	root, problem := filepath.Abs("..")
	if problem != nil {
		t.Fatal(problem)
	}
	if problem := os.Mkdir(filepath.Join(game, "lib"), 0o755); problem != nil {
		t.Fatal(problem)
	}
	if problem := os.Symlink(root, filepath.Join(game, "lib", "still-loading-core")); problem != nil {
		t.Fatal(problem)
	}
	arguments := append(defines, "-I", game, "-f", "cbm", "-DAUTOPLAY=1", "-l", listPath, "-o", programPath, source)
	command := exec.Command("acme", arguments...)
	command.Dir = ".."
	if output, problem := command.CombinedOutput(); problem != nil {
		t.Fatalf("acme: %v\n%s", problem, output)
	}
	program, problem := os.ReadFile(programPath)
	if problem != nil {
		t.Fatal(problem)
	}
	listFile, problem := os.Open(listPath)
	if problem != nil {
		t.Fatal(problem)
	}
	defer listFile.Close()
	symbols := map[string]uint16{}
	for scanner := bufio.NewScanner(listFile); scanner.Scan(); {
		if match := symbolLine.FindStringSubmatch(scanner.Text()); match != nil {
			value, problem := strconv.ParseUint(match[2], 16, 16)
			if problem != nil {
				continue // wider than an address
			}
			symbols[match[1]] = uint16(value)
		}
	}
	return program, symbols
}

// assemble builds the test program.
func assemble(t *testing.T) ([]byte, map[string]uint16) {
	t.Helper()
	return acme(t, "test/main.asm")
}

// languageFile builds a language's file for the test program's place of the texts.
func languageFile(t *testing.T, name string, symbols map[string]uint16) []byte {
	t.Helper()
	source := filepath.Join(t.TempDir(), name+".asm")
	content := fmt.Sprintf("TEXTS = $%04x\nTEXTS_SIZE = $%04x\n* = TEXTS\n!source \"core/gen/%s.asm\"\n",
		symbols["TEXTS"], symbols["TEXTS_SIZE"], name)
	if problem := os.WriteFile(source, []byte(content), 0o644); problem != nil {
		t.Fatal(problem)
	}
	file, _ := acme(t, source)
	return file
}

// load puts the program into a 6502's memory.
func load(program []byte) (*cpu.FlatMemory, *cpu.CPU) {
	memory := cpu.NewFlatMemory()
	memory.StoreBytes(uint16(program[0])|uint16(program[1])<<8, program[2:])
	return memory, cpu.NewCPU(cpu.NMOS, memory)
}

// call sets the processor to a routine that returns to the sentinel.
func call(memory *cpu.FlatMemory, processor *cpu.CPU, routine uint16) {
	memory.StoreAddress(0x1fe, sentinel-1)
	processor.Reg.SP = 0xfd
	processor.SetPC(routine)
}

// screenRow is the text of a screen row from a column on, without the spaces at its end.
func screenRow(memory *cpu.FlatMemory, screen uint16, row, column int) string {
	var chars []rune
	for ; column < 40; column++ {
		code := memory.LoadByte(screen + uint16(row*40+column))
		switch {
		case code >= 1 && code <= 26:
			code += 'a' - 1
		case code >= 0x1b && code <= 0x1f:
			code += 0x40
		case code >= firstAccent && int(code) < firstAccent+len(accents):
			chars = append(chars, accents[code-firstAccent])
			continue
		}
		chars = append(chars, rune(code))
	}
	return strings.TrimRight(string(chars), " ")
}

// printed is a text of a language file and the place of its address.
type printed struct {
	name, words string
	low, high   uint16
}

// printedTexts lists the texts the program reaches through the file's head.
func printedTexts(language sim.Language, symbols map[string]uint16) []printed {
	var texts []printed
	for _, group := range language.Groups {
		if group.Kind != sim.TableText { // of rows that follow each other the first one
			place := symbols[group.Label]
			texts = append(texts, printed{group.Label, group.Words[0], place, place + 1})
			continue
		}
		for index, words := range group.Words {
			texts = append(texts, printed{fmt.Sprintf("%s %d", group.Label, index), words,
				symbols[group.Label+"_lo"] + uint16(index), symbols[group.Label+"_hi"] + uint16(index)})
		}
	}
	return texts
}

// languages are the files of every edition.
func languages(t *testing.T) []sim.Language {
	t.Helper()
	var all []sim.Language
	for _, edition := range sim.Editions {
		files, problem := edition.Languages()
		if problem != nil {
			t.Fatal(problem)
		}
		all = append(all, files...)
	}
	return all
}

// TestPrintsEveryText prints every text of every language file on the 6502 and reads it back from the screen.
func TestPrintsEveryText(t *testing.T) {
	program, symbols := assemble(t)
	for _, language := range languages(t) {
		t.Run(language.Name, func(t *testing.T) {
			memory, processor := load(program)
			file := languageFile(t, language.Name, symbols)
			memory.StoreBytes(symbols["TEXTS"], file[2:])
			if got := memory.LoadAddress(symbols["text_id"]); got != symbols["TEXT_ID"] {
				t.Errorf("the file's id is $%04x, the program wants $%04x", got, symbols["TEXT_ID"])
			}
			if got, want := memory.LoadAddress(symbols["text_end"]), symbols["TEXTS"]+uint16(len(file)-2); got != want {
				t.Errorf("the file says it ends at $%04x, it ends at $%04x", got, want)
			}
			for _, text := range printedTexts(language, symbols) {
				printAndRead(t, memory, processor, symbols, text)
			}
		})
	}
}

// printAndRead prints a text at a fixed place and compares the screen with its words.
func printAndRead(t *testing.T, memory *cpu.FlatMemory, processor *cpu.CPU, symbols map[string]uint16, text printed) {
	t.Helper()
	const row, column = 5, 1
	for cell := uint16(0); cell < 1000; cell++ {
		memory.StoreByte(symbols["SCREEN"]+cell, ' ')
	}
	memory.StoreByte(symbols["prow"], row)
	memory.StoreByte(symbols["pcol"], column)
	call(memory, processor, symbols["print_z"])
	processor.Reg.A, processor.Reg.X = memory.LoadByte(text.low), memory.LoadByte(text.high)
	for steps := 0; processor.Reg.PC != sentinel; steps++ {
		if steps == 100_000 {
			t.Fatalf("%s: print_z hangs", text.name)
		}
		processor.Step()
	}
	rows := strings.Split(text.words, "\n")
	for index, want := range rows {
		if got := screenRow(memory, symbols["SCREEN"], row+index, column); got != strings.TrimRight(want, " ") {
			t.Errorf("%s: row %d is %q, want %q", text.name, index, got, want)
		}
	}
	if got, want := int(memory.LoadByte(symbols["pcol"])), column+sim.Columns(rows[len(rows)-1]); got != want {
		t.Errorf("%s: the cursor is in column %d, want %d", text.name, got, want)
	}
}

// TestSelftest plays the self-test years of every edition on the 6502.
func TestSelftest(t *testing.T) {
	for _, edition := range sim.Editions {
		t.Run(strconv.Itoa(edition.Year), func(t *testing.T) {
			t.Parallel()
			playSelftest(t, edition)
		})
	}
}

func playSelftest(t *testing.T, edition *sim.Edition) {
	t.Helper()
	program, symbols := acme(t, "test/main.asm", fmt.Sprintf("-DEDITION=%d", edition.Year))
	for _, name := range []string{"selftest", "ui_fail", "ui_slot", "ui_step", "hash", "p_score"} {
		if _, ok := symbols[name]; !ok {
			t.Fatalf("no symbol %s", name)
		}
	}
	memory, processor := load(program)
	call(memory, processor, symbols["selftest"])
	steps := 0
	for ; processor.Reg.PC != sentinel; steps++ {
		if steps == maxSteps {
			t.Fatalf("still running after %d instructions (PC $%04x)", steps, processor.Reg.PC)
		}
		processor.Step()
	}
	score := int(memory.LoadAddress(symbols["p_score"])) | int(memory.LoadByte(symbols["p_score"]+2))<<16
	t.Logf("%d instructions, hash %04x, score %d", steps, memory.LoadAddress(symbols["hash"]), score)
	if memory.LoadByte(symbols["ui_fail"]) != 0 {
		t.Fatalf("the 6502 and the rule book differ: year %d, step %d",
			memory.LoadByte(symbols["ui_slot"]), memory.LoadAddress(symbols["ui_step"]))
	}
}
