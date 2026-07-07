package diff

import (
	"strings"
	"testing"
)

func TestSplitClauses(t *testing.T) {
	tests := []struct {
		name     string
		input    string
		expected []string
	}{
		{
			name:     "splits on double newline",
			input:    "First clause.\n\nSecond clause.\n\nThird clause.",
			expected: []string{"First clause.", "Second clause.", "Third clause."},
		},
		{
			name:     "trims whitespace",
			input:    "  Clause one.  \n\n  Clause two.  ",
			expected: []string{"Clause one.", "Clause two."},
		},
		{
			name:     "handles single clause",
			input:    "Only one clause here.",
			expected: []string{"Only one clause here."},
		},
		{
			name:     "handles multiple blank lines",
			input:    "First.\n\n\n\nSecond.",
			expected: []string{"First.", "Second."},
		},
		{
			name:     "empty string",
			input:    "",
			expected: nil,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := SplitClauses(tt.input)
			if len(got) != len(tt.expected) {
				t.Errorf("expected %d clauses, got %d: %v", len(tt.expected), len(got), got)
				return
			}
			for i, c := range got {
				if c != tt.expected[i] {
					t.Errorf("clause[%d]: expected %q, got %q", i, tt.expected[i], c)
				}
			}
		})
	}
}

func TestDiffClauses_NoChanges(t *testing.T) {
	doc := "This agreement is binding.\n\nAll parties must sign.\n\nGoverned by Delaware law."
	result := DiffClauses(doc, doc)

	for _, c := range result {
		if c.Type != "unchanged" {
			t.Errorf("expected all unchanged, got %q for clause: %s", c.Type, c.Text)
		}
	}
}

func TestDiffClauses_Addition(t *testing.T) {
	docA := "Clause one.\n\nClause two."
	docB := "Clause one.\n\nClause two.\n\nClause three (new)."

	result := DiffClauses(docA, docB)

	var addedCount int
	for _, c := range result {
		if c.Type == "added" {
			addedCount++
			if !strings.Contains(c.NewText, "Clause three") {
				t.Errorf("unexpected added clause: %q", c.NewText)
			}
		}
	}
	if addedCount != 1 {
		t.Errorf("expected 1 added clause, got %d", addedCount)
	}
}

func TestDiffClauses_Removal(t *testing.T) {
	docA := "Clause one.\n\nClause two.\n\nClause three."
	docB := "Clause one.\n\nClause three."

	result := DiffClauses(docA, docB)

	var removedCount int
	for _, c := range result {
		if c.Type == "removed" {
			removedCount++
		}
	}
	if removedCount != 1 {
		t.Errorf("expected 1 removed clause, got %d", removedCount)
	}
}

func TestDiffClauses_Changed(t *testing.T) {
	docA := "The Company shall pay $1,000 per month.\n\nThis is clause two."
	docB := "The Company shall pay $2,500 per month.\n\nThis is clause two."

	result := DiffClauses(docA, docB)

	var changedCount int
	for _, c := range result {
		if c.Type == "changed" {
			changedCount++
		}
	}
	if changedCount == 0 {
		t.Error("expected at least 1 changed clause")
	}
}

func TestRenderHTMLDiff(t *testing.T) {
	docA := "The salary is $1,000."
	docB := "The salary is $2,000."

	html := RenderHTMLDiff(docA, docB)

	if !strings.Contains(html, `<ins`) {
		t.Error("expected <ins> tag in HTML diff")
	}
	if !strings.Contains(html, `<del`) {
		t.Error("expected <del> tag in HTML diff")
	}
	if !strings.Contains(html, "legal-diff") {
		t.Error("expected wrapper div with class 'legal-diff'")
	}
}

func TestDiff_FullPipeline(t *testing.T) {
	docA := `THIS NON-DISCLOSURE AGREEMENT is entered into as of January 1, 2024.

The parties agree to maintain confidentiality.

Governing law: Delaware.`

	docB := `THIS NON-DISCLOSURE AGREEMENT is entered into as of March 15, 2024.

The parties agree to maintain strict confidentiality of all shared information.

Governing law: Delaware.

This agreement expires after two (2) years.`

	result := Diff(docA, docB)

	if result.Summary.TotalClauses == 0 {
		t.Error("expected non-zero total clauses")
	}
	if result.HTMLDiff == "" {
		t.Error("expected non-empty HTML diff")
	}
	// docB has one more clause (expiry), so we expect additions
	if result.Summary.AddedClauses == 0 && result.Summary.ChangedClauses == 0 {
		t.Error("expected additions or changes between the two documents")
	}
}

func TestMergePairs(t *testing.T) {
	input := []ClauseDiff{
		{Type: "removed", OldText: "old text", Index: 0},
		{Type: "added", NewText: "new text", Index: 1},
		{Type: "unchanged", Text: "same", Index: 2},
	}

	result := mergePairs(input)

	if len(result) != 2 {
		t.Errorf("expected 2 clauses after merging, got %d", len(result))
	}
	if result[0].Type != "changed" {
		t.Errorf("expected 'changed', got %q", result[0].Type)
	}
	if result[0].OldText != "old text" || result[0].NewText != "new text" {
		t.Errorf("unexpected changed clause values: %+v", result[0])
	}
}
