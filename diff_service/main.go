package main

import (
	"encoding/json"
	"log"
	"net/http"
	"os"

	"github.com/koushik/legaldocgen/diff_service/diff"
)

// DiffRequest is the JSON body for POST /diff
type DiffRequest struct {
	DocA string `json:"doc_a"`
	DocB string `json:"doc_b"`
}

func main() {
	port := os.Getenv("DIFF_SERVICE_PORT")
	if port == "" {
		port = "8080"
	}

	mux := http.NewServeMux()
	mux.HandleFunc("/diff", handleDiff)
	mux.HandleFunc("/health", handleHealth)

	log.Printf("[diff-service] Listening on :%s", port)
	if err := http.ListenAndServe(":"+port, mux); err != nil {
		log.Fatalf("[diff-service] Fatal: %v", err)
	}
}

func handleDiff(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, "Method not allowed", http.StatusMethodNotAllowed)
		return
	}

	var req DiffRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "Invalid JSON body: "+err.Error(), http.StatusBadRequest)
		return
	}

	if req.DocA == "" || req.DocB == "" {
		http.Error(w, "Both doc_a and doc_b are required", http.StatusBadRequest)
		return
	}

	result := diff.Diff(req.DocA, req.DocB)

	w.Header().Set("Content-Type", "application/json")
	w.Header().Set("Access-Control-Allow-Origin", "*")
	if err := json.NewEncoder(w).Encode(result); err != nil {
		log.Printf("[diff-service] Error encoding response: %v", err)
	}
}

func handleHealth(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(http.StatusOK)
	json.NewEncoder(w).Encode(map[string]string{"status": "ok"})
}
