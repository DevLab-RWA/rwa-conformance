// Command report turns the output of forge test into the tables of this repository.
//
//	forge test --match-path test/Conformance.t.sol --json -vv | go run ./tools/report
//	FOUNDRY_PROFILE=broken forge test --match-path test/broken/Broken.t.sol --json | go run ./tools/report -broken
package main

import (
	"bytes"
	"cmp"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strconv"
	"strings"
)

func main() {
	broken := flag.Bool("broken", false, "check that every template found its broken sample")
	root := flag.String("root", ".", "repository root")
	flag.Parse()
	if err := run(os.Stdin, os.Stdout, *root, *broken); err != nil {
		fmt.Fprintln(os.Stderr, "report:", err)
		os.Exit(1)
	}
}

func run(in io.Reader, out io.Writer, root string, broken bool) error {
	data, err := io.ReadAll(in)
	if err != nil {
		return err
	}
	suites, err := parse(data)
	if err != nil {
		return err
	}
	if broken {
		if err := checkBroken(suites); err != nil {
			return err
		}
		fmt.Fprintln(out, "every template found its broken sample")
		return nil
	}
	capabilities, gas, err := collect(suites)
	if err != nil {
		return err
	}
	return save(root, capabilities, gas)
}

type testResult struct {
	Status string   `json:"status"`
	Reason *string  `json:"reason"`
	Logs   []string `json:"decoded_logs"`
}

type suite struct {
	Tests map[string]testResult `json:"test_results"`
}

func parse(data []byte) (map[string]suite, error) {
	// A first build and failing invariants print other lines before the result
	start := bytes.Index(data, []byte("{\"test/"))
	if start < 0 {
		return nil, errors.New("no JSON from forge test; run forge test without --json to see why")
	}
	var suites map[string]suite
	if err := json.NewDecoder(bytes.NewReader(data[start:])).Decode(&suites); err != nil {
		return nil, fmt.Errorf("output of forge test: %w", err)
	}
	return suites, nil
}

// table keeps cells by row and column.
type table struct {
	columns []string
	rows    map[string]row
}

type row struct {
	name, action string
	cells        map[string]cell
}

type cell struct {
	text, reason string
}

func (t *table) add(column, id, name, action string, c cell) error {
	if t.rows == nil {
		t.rows = map[string]row{}
	}
	if !slices.Contains(t.columns, column) {
		t.columns = append(t.columns, column)
	}
	r, ok := t.rows[id]
	if !ok {
		r = row{name: name, action: action, cells: map[string]cell{}}
		t.rows[id] = r
	}
	if r.name != name || r.action != action {
		return fmt.Errorf("row %s has two names: %q and %q", id, r.name, name)
	}
	if _, twice := r.cells[column]; twice {
		return fmt.Errorf("row %s has two results for %s", id, column)
	}
	r.cells[column] = c
	return nil
}

var (
	scenarioIDs = []string{"01", "02", "03", "04", "05", "06", "07", "08a", "08b", "08c", "09", "10"}
	gasIDs      = []string{"01", "02", "03", "04", "05", "06", "07", "08", "09", "10", "11", "12", "13"}
)

func (t *table) size() (n int) {
	for _, r := range t.rows {
		n += len(r.cells)
	}
	return n
}

var standard = regexp.MustCompile(`^ERC-(\d+)`)

// finish sorts the columns by the number of the standard and checks for gaps.
func (t *table) finish(want []string) error {
	if ids := t.ids(); !slices.Equal(ids, want) {
		return fmt.Errorf("rows %v, want %v", ids, want)
	}
	number := func(column string) int {
		m := standard.FindStringSubmatch(column)
		if m == nil {
			return 0
		}
		n, _ := strconv.Atoi(m[1])
		return n
	}
	slices.SortFunc(t.columns, func(a, b string) int {
		return cmp.Or(cmp.Compare(number(a), number(b)), cmp.Compare(a, b))
	})
	for id, r := range t.rows {
		if len(r.cells) != len(t.columns) {
			return fmt.Errorf("row %s has %d of %d results", id, len(r.cells), len(t.columns))
		}
	}
	return nil
}

func (t *table) ids() []string {
	var ids []string
	for id := range t.rows {
		ids = append(ids, id)
	}
	slices.Sort(ids)
	return ids
}

func collect(suites map[string]suite) (capabilities, gas *table, err error) {
	capabilities, gas = &table{}, &table{}
	for name, s := range suites {
		before := capabilities.size() + gas.size()
		for test, result := range s.Tests {
			if result.Status != "Success" {
				return nil, nil, fmt.Errorf("%s %s did not pass", name, test)
			}
			for _, line := range result.Logs {
				f := strings.Split(line, "|")
				switch {
				case f[0] == "SCENARIO" && len(f) == 8:
					c := cell{text: f[5], reason: f[7]}
					if f[6] == "sample" {
						c.text += " \\*"
					}
					err = capabilities.add(f[1], f[2], f[3], f[4], c)
				case f[0] == "GAS" && len(f) == 5:
					err = gas.add(f[1], f[2], f[3], "", cell{text: thousands(f[4])})
				case f[0] == "SCENARIO" || f[0] == "GAS":
					err = fmt.Errorf("unexpected line %q", line)
				}
				if err != nil {
					return nil, nil, err
				}
			}
		}
		if added := capabilities.size() + gas.size() - before; added != len(scenarioIDs)+len(gasIDs) {
			return nil, nil, fmt.Errorf("%s gave %d results, want %d; run forge test with -vv", name, added, len(scenarioIDs)+len(gasIDs))
		}
	}
	return capabilities, gas, errors.Join(capabilities.finish(scenarioIDs), gas.finish(gasIDs))
}

func thousands(s string) string {
	if s == "" {
		return "-"
	}
	for i := len(s) - 3; i > 0; i -= 3 {
		s = s[:i] + " " + s[i:]
	}
	return s
}

func (t *table) markdown(first string, withAction, right bool) string {
	head := []string{"#", first}
	if withAction {
		head = append(head, "Action")
	}
	fixed := len(head)
	head = append(head, t.columns...)
	align := make([]string, len(head))
	for i := range align {
		align[i] = "---"
		if right && i >= fixed {
			align[i] = "---:"
		}
	}
	var b strings.Builder
	line := func(cells []string) { fmt.Fprintf(&b, "| %s |\n", strings.Join(cells, " | ")) }
	line(head)
	line(align)
	for _, id := range t.ids() {
		r := t.rows[id]
		cells := []string{strings.TrimPrefix(id, "0"), r.name}
		if withAction {
			cells = append(cells, r.action)
		}
		for _, column := range t.columns {
			cells = append(cells, r.cells[column].text)
		}
		line(cells)
	}
	return b.String()
}

func (t *table) reasons() string {
	var b strings.Builder
	b.WriteString("| # | Token | Revert reason |\n| --- | --- | --- |\n")
	for _, id := range t.ids() {
		for _, column := range t.columns {
			if reason := t.rows[id].cells[column].reason; reason != "" {
				fmt.Fprintf(&b, "| %s | %s | `%s` |\n", strings.TrimPrefix(id, "0"), column, reason)
			}
		}
	}
	return b.String()
}

const (
	capabilitiesNote = `\* the function or the rule behind this result belongs to the sample; the text of the standard does not define it.
`
	gasNote = "Gas of whole transactions, including the base 21 000 and the refund. A dash means that the step does not exist.\n"
	origin  = "<!-- Built by tools/report from the output of forge test. Do not edit. -->\n\n"
)

func save(root string, capabilities, gas *table) error {
	capabilityTable := capabilities.markdown("Scenario", true, false) + "\n" + capabilitiesNote
	gasTable := gas.markdown("Step", false, true) + "\n" + gasNote
	readme := filepath.Join(root, "README.md")
	text, err := os.ReadFile(readme)
	if err != nil {
		return err
	}
	page := string(text)
	for name, body := range map[string]string{"capabilities": capabilityTable, "gas": gasTable} {
		if page, err = insert(page, name, body); err != nil {
			return err
		}
	}
	files := map[string]string{
		"results/capabilities.md": origin + "# Capabilities\n\n" + capabilityTable + "\n## Why a step was refused\n\n" + capabilities.reasons(),
		"results/gas.md":          origin + "# Gas\n\n" + gasTable,
		"README.md":               page,
	}
	if err := os.MkdirAll(filepath.Join(root, "results"), 0o755); err != nil {
		return err
	}
	for name, body := range files {
		if err := os.WriteFile(filepath.Join(root, name), []byte(body), 0o644); err != nil {
			return err
		}
	}
	return nil
}

// insert replaces the text between the two markers of a table.
func insert(page, name, body string) (string, error) {
	start, end := "<!-- "+name+":start -->\n", "<!-- "+name+":end -->"
	i, j := strings.Index(page, start), strings.Index(page, end)
	if i < 0 || j < i {
		return "", fmt.Errorf("README.md has no place for the %s table", name)
	}
	return page[:i+len(start)] + "\n" + body + "\n" + page[j:], nil
}

// found lists the tests that have to fail on each broken sample, with the reason.
var found = map[string]map[string]string{
	"BrokenAccessAttacks":   {"test_outsiderCannotMint": "an outsider did a privileged step"},
	"BrokenAllowance":       {"test_outsiderCannotSpendWithoutAllowance": "spent without an allowance"},
	"BrokenFreezeAndPause":  {"invariant_frozenTokensStay": "frozen tokens were spent", "invariant_noTransferWhilePaused": "tokens moved during a pause"},
	"BrokenIncomeRules":     {"invariant_moneyCoversUnclaimed": "custody differs from the unclaimed money", "invariant_paidOnceAndExactly": "a claim paid a wrong amount"},
	"BrokenMintAttacks":     {"test_foreignSignature": "minted without a valid signature", "test_changedAmount": "minted without a valid signature"},
	"BrokenPayoutAttacks":   {"test_reentryPaysOnce": "re-entry was paid twice"},
	"BrokenRedemptionRules": {"invariant_pricePublishedAfterRequest": "settled without a later price"},
	"BrokenSupplyRules":     {"invariant_supplyIsAttested": "supply differs from the signed amounts"},
	"BrokenTransferRules":   {"invariant_onlyAdmittedReceive": "tokens reached an address without admission"},
}

func checkBroken(suites map[string]suite) error {
	var problems []error
	seen := map[string]bool{}
	for name, s := range suites {
		contract := name[strings.LastIndex(name, ":")+1:]
		expected, known := found[contract]
		if !known {
			problems = append(problems, fmt.Errorf("%s is not listed in tools/report", contract))
			continue
		}
		seen[contract] = true
		for test, reason := range expected {
			result, ok := s.Tests[test+"()"]
			switch {
			case !ok:
				problems = append(problems, fmt.Errorf("%s has no %s", contract, test))
			case result.Status != "Failure" || result.Reason == nil || !strings.Contains(*result.Reason, reason):
				problems = append(problems, fmt.Errorf("%s missed the flaw in %s", test, contract))
			}
		}
	}
	for contract := range found {
		if !seen[contract] {
			problems = append(problems, fmt.Errorf("%s did not run", contract))
		}
	}
	return errors.Join(problems...)
}
