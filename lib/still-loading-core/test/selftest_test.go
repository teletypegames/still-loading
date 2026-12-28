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

var symbolLine = regexp.MustCompile(`^\s*(\w+)\s*=\s*\$([0-9a-f]+)`)

// assemble builds the test program; it returns the file's bytes and ACME's symbols.
func assemble(t *testing.T) ([]byte, map[string]uint16) {
	t.Helper()
	directory := t.TempDir()
	programPath, listPath := filepath.Join(directory, "test.prg"), filepath.Join(directory, "sym.txt")
	command := exec.Command("acme", "-f", "cbm", "-DAUTOPLAY=1", "-l", listPath, "-o", programPath, "test/main.asm")
	command.Dir = ".."
	if output, err := command.CombinedOutput(); err != nil {
		t.Fatalf("acme: %v\n%s", err, output)
	}
	program, err := os.ReadFile(programPath)
	if err != nil {
		t.Fatal(err)
	}
	listFile, err := os.Open(listPath)
	if err != nil {
		t.Fatal(err)
	}
	defer listFile.Close()
	symbols := map[string]uint16{}
	for scanner := bufio.NewScanner(listFile); scanner.Scan(); {
		if match := symbolLine.FindStringSubmatch(scanner.Text()); match != nil {
			value, err := strconv.ParseUint(match[2], 16, 16)
			if err != nil {
				continue // wider than an address
			}
			symbols[match[1]] = uint16(value)
		}
	}
	return program, symbols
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
	var chars []byte
	for ; column < 40; column++ {
		code := memory.LoadByte(screen + uint16(row*40+column))
		switch {
		case code >= 1 && code <= 26:
			code += 'a' - 1
		case code >= 0x1b && code <= 0x1f:
			code += 0x40
		}
		chars = append(chars, code)
	}
	return strings.TrimRight(string(chars), " ")
}

// TestPrintsEveryText prints every text of the screens on the 6502 and reads it back from the screen.
func TestPrintsEveryText(t *testing.T) {
	program, symbols := assemble(t)
	memory, processor := load(program)
	const row, column = 5, 1
	texts := append([]sim.Text{}, sim.ScreenTexts...)
	for _, table := range sim.ScreenTables {
		for index, words := range table.Words {
			texts = append(texts, sim.Text{Label: fmt.Sprintf("%s_%d", table.Name, index), Words: words})
		}
	}
	for index, news := range sim.NewsList {
		texts = append(texts, sim.Text{Label: fmt.Sprintf("tx_newstag_%d", index), Words: news.Tag},
			sim.Text{Label: fmt.Sprintf("tx_news1_%d", index), Words: news.Lines[0]})
	}
	for _, text := range texts {
		address, ok := symbols[text.Label]
		if !ok {
			t.Errorf("no symbol %s", text.Label)
			continue
		}
		for cell := uint16(0); cell < 1000; cell++ {
			memory.StoreByte(symbols["SCREEN"]+cell, ' ')
		}
		memory.StoreByte(symbols["prow"], row)
		memory.StoreByte(symbols["pcol"], column)
		call(memory, processor, symbols["print_z"])
		processor.Reg.A, processor.Reg.X = byte(address), byte(address>>8)
		for steps := 0; processor.Reg.PC != sentinel; steps++ {
			if steps == 100_000 {
				t.Fatalf("%s: print_z hangs", text.Label)
			}
			processor.Step()
		}
		rows := strings.Split(text.Words, "\n")
		for index, want := range rows {
			if got := screenRow(memory, symbols["SCREEN"], row+index, column); got != strings.TrimRight(want, " ") {
				t.Errorf("%s: row %d is %q, want %q", text.Label, index, got, want)
			}
		}
		if got, want := int(memory.LoadByte(symbols["pcol"])), column+len(rows[len(rows)-1]); got != want {
			t.Errorf("%s: the cursor is in column %d, want %d", text.Label, got, want)
		}
	}
}

func TestSelftest(t *testing.T) {
	program, symbols := assemble(t)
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
