package main

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/koushik/legaldocgen/diff_service/diff"
)

func TestHandleHealth(t *testing.T) {
	req := httptest.NewRequest(http.MethodGet, "/health", nil)
	w := httptest.NewRecorder()

	handleHealth(w, req)

	if w.Code != http.StatusOK {
		t.Errorf("expected status 200, got %d", w.Code)
	}

	var body map[string]string
	if err := json.NewDecoder(w.Body).Decode(&body); err != nil {
		t.Fatalf("invalid JSON response: %v", err)
	}
	if body["status"] != "ok" {
		t.Errorf("expected status 'ok', got %q", body["status"])
	}
}

func TestHandleDiff_ValidRequest(t *testing.T) {
	payload := DiffRequest{
		DocA: "The salary is $1,000 per month.\n\nAll parties agree.",
		DocB: "The salary is $2,000 per month.\n\nAll parties agree.",
	}
	body, _ := json.Marshal(payload)

	req := httptest.NewRequest(http.MethodPost, "/diff", bytes.NewReader(body))
	req.Header.Set("Content-Type", "application/json")
	w := httptest.NewRecorder()

	handleDiff(w, req)

	if w.Code != http.StatusOK {
		t.Errorf("expected status 200, got %d: %s", w.Code, w.Body.String())
	}

	var result diff.DiffResult
	if err := json.NewDecoder(w.Body).Decode(&result); err != nil {
		t.Fatalf("invalid JSON response: %v", err)
	}
	if result.HTMLDiff == "" {
		t.Error("expected non-empty html_diff")
	}
	if result.Summary.TotalClauses == 0 {
		t.Error("expected non-zero total clauses")
	}
}

func TestHandleDiff_MethodNotAllowed(t *testing.T) {
	req := httptest.NewRequest(http.MethodGet, "/diff", nil)
	w := httptest.NewRecorder()

	handleDiff(w, req)

	if w.Code != http.StatusMethodNotAllowed {
		t.Errorf("expected 405, got %d", w.Code)
	}
}

func TestHandleDiff_EmptyBody(t *testing.T) {
	payload := DiffRequest{DocA: "", DocB: "something"}
	body, _ := json.Marshal(payload)

	req := httptest.NewRequest(http.MethodPost, "/diff", bytes.NewReader(body))
	w := httptest.NewRecorder()

	handleDiff(w, req)

	if w.Code != http.StatusBadRequest {
		t.Errorf("expected 400, got %d", w.Code)
	}
}

func TestHandleDiff_InvalidJSON(t *testing.T) {
	req := httptest.NewRequest(http.MethodPost, "/diff", strings.NewReader("{invalid"))
	req.Header.Set("Content-Type", "application/json")
	w := httptest.NewRecorder()

	handleDiff(w, req)

	if w.Code != http.StatusBadRequest {
		t.Errorf("expected 400, got %d", w.Code)
	}
}

func TestHandleDiff_IdenticalDocuments(t *testing.T) {
	doc := "Clause one.\n\nClause two.\n\nClause three."
	payload := DiffRequest{DocA: doc, DocB: doc}
	body, _ := json.Marshal(payload)

	req := httptest.NewRequest(http.MethodPost, "/diff", bytes.NewReader(body))
	req.Header.Set("Content-Type", "application/json")
	w := httptest.NewRecorder()

	handleDiff(w, req)

	if w.Code != http.StatusOK {
		t.Errorf("expected 200, got %d", w.Code)
	}

	var result diff.DiffResult
	json.NewDecoder(w.Body).Decode(&result)

	if result.Summary.AddedClauses != 0 || result.Summary.RemovedClauses != 0 || result.Summary.ChangedClauses != 0 {
		t.Errorf("expected no differences for identical docs, got: %+v", result.Summary)
	}
}
