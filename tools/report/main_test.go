package main

import (
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
)

// lines gives a full set of results for one token.
func lines(token, outcome, origin, reason, gas string) []string {
	var all []string
	for _, id := range scenarioIDs {
		all = append(all, "SCENARIO|"+token+"|"+id+"|Name "+id+"|-|"+outcome+"|"+origin+"|"+reason)
	}
	for _, id := range gasIDs {
		all = append(all, "GAS|"+token+"|"+id+"|Cost "+id+"|"+gas)
	}
	return append(all, "some other line")
}

func passed(tokens ...[]string) map[string]suite {
	suites := map[string]suite{}
	for i, logs := range tokens {
		suites[fmt.Sprintf("test/A.t.sol:A%d", i)] = suite{Tests: map[string]testResult{"test_a()": {Status: "Success", Logs: logs}}}
	}
	return suites
}

func TestTables(t *testing.T) {
	root := t.TempDir()
	page := "top\n<!-- capabilities:start -->\nold\n<!-- capabilities:end -->\nmiddle\n<!-- gas:start -->\n<!-- gas:end -->\nend\n"
	if err := os.WriteFile(filepath.Join(root, "README.md"), []byte(page), 0o644); err != nil {
		t.Fatal(err)
	}
	capabilities, gas, err := collect(passed(
		lines("ERC-7943, X", "not supported", "standard", "", ""),
		lines("ERC-20", "refused", "sample", "No()", "1234567"),
		lines("ERC-1400", "done", "standard", "", "21000"),
	))
	if err != nil {
		t.Fatal(err)
	}
	for range 2 {
		if err := save(root, capabilities, gas); err != nil {
			t.Fatal(err)
		}
	}
	readme, _ := os.ReadFile(filepath.Join(root, "README.md"))
	for _, want := range []string{
		"top\n", "\nmiddle\n", "\nend\n",
		"| # | Scenario | Action | ERC-20 | ERC-1400 | ERC-7943, X |\n",
		"| 1 | Name 01 | - | refused \\* | done | not supported |\n| 2 | Name 02 | - |",
		"| 8a | Name 08a | - |",
		"| 1 | Cost 01 | 1 234 567 | 21 000 | - |\n",
	} {
		if !strings.Contains(string(readme), want) {
			t.Errorf("README has no %q:\n%s", want, readme)
		}
	}
	if strings.Contains(string(readme), "old") {
		t.Error("the old table is still there")
	}
	if strings.Count(string(readme), "Name 01") != 1 {
		t.Error("a second run repeats the table")
	}
	file, _ := os.ReadFile(filepath.Join(root, "results", "capabilities.md"))
	if !strings.Contains(string(file), "| 2 | ERC-20 | `No()` |") {
		t.Errorf("no revert reason:\n%s", file)
	}
}

func TestBadInput(t *testing.T) {
	full := func() []string { return lines("A", "done", "standard", "", "1") }
	failed := passed(full())
	failed["test/B.t.sol:B"] = suite{Tests: map[string]testResult{"test_b()": {Status: "Failure"}}}
	for name, suites := range map[string]map[string]suite{
		"failed test":        failed,
		"missing result":     passed(full()[1:]),
		"repeated result":    passed(append(full(), full()[0])),
		"same token twice":   passed(full(), full()),
		"suite without logs": passed(full(), nil),
		"short line":         passed(append(full(), "SCENARIO|A|01")),
		"nothing":            {},
	} {
		if _, _, err := collect(suites); err == nil {
			t.Errorf("%s: no error", name)
		}
	}
	if _, err := parse([]byte("Error: Compilation failed")); err == nil {
		t.Error("no error without JSON")
	}
}

func TestParseSkipsOtherLines(t *testing.T) {
	data := "Compiling 3 files\n{\"event\":\"failure\"}\n{\"test/A.t.sol:A\":{\"test_results\":{\"test_a()\":{\"status\":\"Success\"}}}}\n"
	suites, err := parse([]byte(data))
	if err != nil || suites["test/A.t.sol:A"].Tests["test_a()"].Status != "Success" {
		t.Fatalf("%v %v", suites, err)
	}
}

func TestCheckBroken(t *testing.T) {
	all := func() map[string]suite {
		suites := map[string]suite{}
		for contract, tests := range found {
			s := suite{Tests: map[string]testResult{}}
			for test, reason := range tests {
				reason += ": 1 != 0"
				s.Tests[test+"()"] = testResult{Status: "Failure", Reason: &reason}
			}
			suites["test/broken/Broken.t.sol:"+contract] = s
		}
		return suites
	}
	if err := checkBroken(all()); err != nil {
		t.Fatal(err)
	}
	missed := all()
	missed["test/broken/Broken.t.sol:BrokenSupplyRules"].Tests["invariant_supplyIsAttested()"] = testResult{Status: "Success"}
	other := "set-up failed"
	wrong := all()
	wrong["test/broken/Broken.t.sol:BrokenSupplyRules"].Tests["invariant_supplyIsAttested()"] = testResult{Status: "Failure", Reason: &other}
	absent := all()
	delete(absent, "test/broken/Broken.t.sol:BrokenSupplyRules")
	unknown := all()
	unknown["test/broken/Broken.t.sol:New"] = suite{}
	for name, suites := range map[string]map[string]suite{"missed": missed, "another reason": wrong, "absent": absent, "unknown": unknown} {
		if checkBroken(suites) == nil {
			t.Errorf("%s: no error", name)
		}
	}
}

// The versions in README have to be the ones that scripts/deps.sh downloads.
func TestReadmeNamesPinnedCommits(t *testing.T) {
	script, err := os.ReadFile("../../scripts/deps.sh")
	if err != nil {
		t.Fatal(err)
	}
	readme, err := os.ReadFile("../../README.md")
	if err != nil {
		t.Fatal(err)
	}
	pins := regexp.MustCompile(`(?m)^fetch \S+ (\S+) ([0-9a-f]{40})$`).FindAllStringSubmatch(string(script), -1)
	if len(pins) != 12 {
		t.Fatalf("%d pinned repositories", len(pins))
	}
	for _, pin := range pins {
		if link := "https://github.com/" + pin[1] + "/tree/" + pin[2]; !strings.Contains(string(readme), link) {
			t.Errorf("README has no %s", link)
		}
	}
}

// Every rule of rwa-watch and every checklist item named in an incident has to exist.
func TestIncidentReferences(t *testing.T) {
	list, err := os.ReadFile("../../security/checklist.md")
	if err != nil {
		t.Fatal(err)
	}
	items := map[string]bool{}
	for _, m := range regexp.MustCompile(`(?m)^\| ([CO]\d+) \|`).FindAllStringSubmatch(string(list), -1) {
		if items[m[1]] {
			t.Errorf("checklist item %s is there twice", m[1])
		}
		items[m[1]] = true
	}
	files, _ := filepath.Glob("../../security/incidents/*.md")
	if len(files) != 7 {
		t.Fatalf("%d files, want six incidents and the index", len(files))
	}
	for _, name := range files {
		text, err := os.ReadFile(name)
		if err != nil {
			t.Fatal(err)
		}
		named := regexp.MustCompile(`\b[CO]\d{1,2}\b`).FindAllString(string(text), -1)
		if len(named) == 0 {
			t.Errorf("%s names no checklist item", name)
		}
		for _, item := range named {
			if !items[item] {
				t.Errorf("%s names the unknown item %s", name, item)
			}
		}
	}
}
