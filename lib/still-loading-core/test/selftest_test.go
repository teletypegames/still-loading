// The self-test of still-loading-core: test/main.asm (the rules, without a machine around
// them) is assembled with ACME, and its selftest routine runs on an emulated 6502. The
// careful bot plays the years of core/gen/selftest.asm; every state has to equal the one
// the Go rule book (tools/sl) wrote there.
package test

import (
	"bufio"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strconv"
	"testing"

	"github.com/beevik/go6502/cpu"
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

func TestSelftest(t *testing.T) {
	program, symbols := assemble(t)
	for _, name := range []string{"selftest", "ui_fail", "ui_slot", "ui_step", "hash", "p_score"} {
		if _, ok := symbols[name]; !ok {
			t.Fatalf("no symbol %s", name)
		}
	}
	memory := cpu.NewFlatMemory()
	memory.StoreBytes(uint16(program[0])|uint16(program[1])<<8, program[2:])
	processor := cpu.NewCPU(cpu.NMOS, memory)
	memory.StoreAddress(0x1fe, sentinel-1)
	processor.Reg.SP = 0xfd
	processor.SetPC(symbols["selftest"])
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
