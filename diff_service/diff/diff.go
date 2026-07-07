package diff

import (
	"fmt"
	"regexp"
	"strings"

	"github.com/sergi/go-diff/diffmatchpatch"
)

// Clause represents a paragraph/section of a legal document.
type Clause struct {
	Index int    `json:"index"`
	Text  string `json:"text"`
}

// ClauseDiff represents a single changed clause.
type ClauseDiff struct {
	Type    string `json:"type"`   // "added", "removed", "changed", "unchanged"
	OldText string `json:"old_text,omitempty"`
	NewText string `json:"new_text,omitempty"`
	Text    string `json:"text,omitempty"` // for unchanged
	Index   int    `json:"index"`
}

// VariableChange represents a changed template variable value.
type VariableChange struct {
	Name     string `json:"name"`
	OldValue string `json:"old_value"`
	NewValue string `json:"new_value"`
}

// DiffResult is the full structured diff response.
type DiffResult struct {
	Clauses   []ClauseDiff     `json:"clauses"`
	Variables []VariableChange `json:"variables"`
	HTMLDiff  string           `json:"html_diff"`
	Summary   DiffSummary      `json:"summary"`
}

// DiffSummary is a high-level overview of what changed.
type DiffSummary struct {
	TotalClauses   int `json:"total_clauses"`
	AddedClauses   int `json:"added_clauses"`
	RemovedClauses int `json:"removed_clauses"`
	ChangedClauses int `json:"changed_clauses"`
	VariablesChanged int `json:"variables_changed"`
}

// varPattern matches {{variable_name}} placeholders.
var varPattern = regexp.MustCompile(`\{\{(\w+)\}\}`)

// SplitClauses splits a document into clauses by double-newline (paragraph boundary).
func SplitClauses(doc string) []string {
	// Normalize line endings
	doc = strings.ReplaceAll(doc, "\r\n", "\n")
	// Split on blank lines (paragraph separator)
	parts := regexp.MustCompile(`\n{2,}`).Split(doc, -1)
	var clauses []string
	for _, p := range parts {
		trimmed := strings.TrimSpace(p)
		if trimmed != "" {
			clauses = append(clauses, trimmed)
		}
	}
	return clauses
}

// ExtractVariables returns a map of variable name -> value found in a document.
// Since we're comparing rendered documents (variables already substituted),
// we look for any residual {{placeholders}} that were NOT filled in.
// For filled-in values, callers should pass the raw template + rendered pair.
func ExtractVariables(template, rendered string) map[string]string {
	vars := make(map[string]string)
	placeholders := varPattern.FindAllStringSubmatch(template, -1)
	for _, m := range placeholders {
		name := m[1]
		// Try to find what value replaced {{name}} in the rendered doc
		// by building a regex around the surrounding context
		idx := strings.Index(template, m[0])
		if idx == -1 {
			continue
		}
		before := ""
		after := ""
		if idx > 10 {
			before = regexp.QuoteMeta(strings.TrimSpace(template[idx-10:idx]))
		}
		end := idx + len(m[0])
		if end+10 < len(template) {
			after = regexp.QuoteMeta(strings.TrimSpace(template[end : end+10]))
		}
		if before != "" || after != "" {
			pattern := before + `(.+?)` + after
			re, err := regexp.Compile(pattern)
			if err == nil {
				if sub := re.FindStringSubmatch(rendered); len(sub) > 1 {
					vars[name] = strings.TrimSpace(sub[1])
				}
			}
		}
	}
	return vars
}

// CompareVariables diffs variable maps extracted from two documents.
func CompareVariables(varsA, varsB map[string]string) []VariableChange {
	var changes []VariableChange
	seen := make(map[string]bool)

	for name, valA := range varsA {
		seen[name] = true
		valB, exists := varsB[name]
		if !exists {
			changes = append(changes, VariableChange{Name: name, OldValue: valA, NewValue: ""})
		} else if valA != valB {
			changes = append(changes, VariableChange{Name: name, OldValue: valA, NewValue: valB})
		}
	}
	for name, valB := range varsB {
		if !seen[name] {
			changes = append(changes, VariableChange{Name: name, OldValue: "", NewValue: valB})
		}
	}
	return changes
}

// DiffClauses computes a clause-level diff between two documents.
func DiffClauses(docA, docB string) []ClauseDiff {
	clausesA := SplitClauses(docA)
	clausesB := SplitClauses(docB)

	// Build LCS-based diff using Myers algorithm via go-diff at clause level.
	// We treat each clause as a single "line" for the line-mode diff.
	aText := clausesToLineText(clausesA)
	bText := clausesToLineText(clausesB)

	dmp := diffmatchpatch.New()
	a, b, lineArray := dmp.DiffLinesToChars(aText, bText)
	diffs := dmp.DiffMain(a, b, false)
	diffs = dmp.DiffCharsToLines(diffs, lineArray)

	var result []ClauseDiff
	idx := 0

	for _, d := range diffs {
		// Each diff chunk may contain multiple clauses (lines)
		lines := strings.Split(strings.TrimRight(d.Text, "\n"), "\n")
		for _, line := range lines {
			clause := strings.TrimSpace(line)
			if clause == "" {
				continue
			}
			switch d.Type {
			case diffmatchpatch.DiffEqual:
				result = append(result, ClauseDiff{
					Type:  "unchanged",
					Text:  clause,
					Index: idx,
				})
			case diffmatchpatch.DiffInsert:
				result = append(result, ClauseDiff{
					Type:    "added",
					NewText: clause,
					Index:   idx,
				})
			case diffmatchpatch.DiffDelete:
				result = append(result, ClauseDiff{
					Type:    "removed",
					OldText: clause,
					Index:   idx,
				})
			}
			idx++
		}
	}

	// Post-process: pair adjacent remove+add as "changed"
	return mergePairs(result)
}

// mergePairs converts adjacent (removed, added) pairs into "changed" entries.
func mergePairs(diffs []ClauseDiff) []ClauseDiff {
	var out []ClauseDiff
	for i := 0; i < len(diffs); i++ {
		if i+1 < len(diffs) && diffs[i].Type == "removed" && diffs[i+1].Type == "added" {
			out = append(out, ClauseDiff{
				Type:    "changed",
				OldText: diffs[i].OldText,
				NewText: diffs[i+1].NewText,
				Index:   diffs[i].Index,
			})
			i++ // skip next
		} else {
			out = append(out, diffs[i])
		}
	}
	return out
}

// clausesToLineText converts clauses to a newline-separated string suitable for line-mode diff.
func clausesToLineText(clauses []string) string {
	return strings.Join(clauses, "\n") + "\n"
}

// RenderHTMLDiff produces an HTML string with <ins>/<del> markup for inline word-level diffs.
func RenderHTMLDiff(docA, docB string) string {
	dmp := diffmatchpatch.New()
	diffs := dmp.DiffMain(docA, docB, true)
	diffs = dmp.DiffCleanupSemantic(diffs)

	var sb strings.Builder
	sb.WriteString(`<div class="legal-diff">`)
	for _, d := range diffs {
		escaped := htmlEscape(d.Text)
		switch d.Type {
		case diffmatchpatch.DiffEqual:
			sb.WriteString(fmt.Sprintf(`<span class="diff-equal">%s</span>`, escaped))
		case diffmatchpatch.DiffInsert:
			sb.WriteString(fmt.Sprintf(`<ins class="diff-added">%s</ins>`, escaped))
		case diffmatchpatch.DiffDelete:
			sb.WriteString(fmt.Sprintf(`<del class="diff-removed">%s</del>`, escaped))
		}
	}
	sb.WriteString(`</div>`)
	return sb.String()
}

// htmlEscape escapes characters unsafe in HTML.
func htmlEscape(s string) string {
	s = strings.ReplaceAll(s, "&", "&amp;")
	s = strings.ReplaceAll(s, "<", "&lt;")
	s = strings.ReplaceAll(s, ">", "&gt;")
	s = strings.ReplaceAll(s, "\n", "<br>")
	return s
}

// Diff is the main entry point — runs the full diff pipeline.
func Diff(docA, docB string) DiffResult {
	clauses := DiffClauses(docA, docB)

	// Compute summary
	summary := DiffSummary{TotalClauses: len(clauses)}
	for _, c := range clauses {
		switch c.Type {
		case "added":
			summary.AddedClauses++
		case "removed":
			summary.RemovedClauses++
		case "changed":
			summary.ChangedClauses++
		}
	}

	htmlDiff := RenderHTMLDiff(docA, docB)

	return DiffResult{
		Clauses:  clauses,
		HTMLDiff: htmlDiff,
		Summary:  summary,
	}
}
