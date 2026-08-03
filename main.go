package main

import (
	"encoding/json"
	"log"
	"net/http"
	"strconv"
	"time"

	"github.com/prometheus/client_golang/prometheus"
	"github.com/prometheus/client_golang/prometheus/promauto"
	"github.com/prometheus/client_golang/prometheus/promhttp"
)

type Response struct {
	Nome    string `json:"nome"`
	Horario string `json:"horario"`
}

var (
	httpRequestsTotal = promauto.NewCounterVec(
		prometheus.CounterOpts{
			Name: "http_requests_total",
			Help: "Total de requisições HTTP processadas.",
		},
		[]string{"method", "handler", "status"},
	)
)

type responseWriterInterceptor struct {
	http.ResponseWriter
	statusCode int
}

func (w *responseWriterInterceptor) WriteHeader(statusCode int) {
	w.statusCode = statusCode
	w.ResponseWriter.WriteHeader(statusCode)
}

func prometheusMiddleware(next http.HandlerFunc, handlerName string) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		
		interceptor := &responseWriterInterceptor{
			ResponseWriter: w,
			statusCode:     http.StatusOK,
		}

		next(interceptor, r)

		httpRequestsTotal.WithLabelValues(
			r.Method,
			handlerName,
			strconv.Itoa(interceptor.statusCode),
		).Inc()
		
		_ = start 
	}
}

func projetoKorpHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet {
		http.Error(w, "method not allowed", http.StatusMethodNotAllowed)
		return
	}

	resp := Response{
		Nome:    "Projeto Korp",
		Horario: time.Now().UTC().Format(time.RFC3339),
	}

	w.Header().Set("Content-Type", "application/json")
	if err := json.NewEncoder(w).Encode(resp); err != nil {
		log.Printf("failed to encode response: %v", err)
	}
}

func healthHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet {
		http.Error(w, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	w.WriteHeader(http.StatusOK)
	w.Write([]byte("{\"status\":\"ok\"}"))
}

func errorHandler(w http.ResponseWriter, r *http.Request) {
    http.Error(w, "[SIMULATED] Database is down!", http.StatusInternalServerError)
}

func main() {
	http.HandleFunc("/projeto-korp", prometheusMiddleware(projetoKorpHandler, "/projeto-korp"))
	http.HandleFunc("/health", prometheusMiddleware(healthHandler, "/health"))
	http.HandleFunc("/error", prometheusMiddleware(errorHandler, "/error"))
	
	http.Handle("/metrics", promhttp.Handler())

	log.Println("http-server-projeto-korp listening on :8080")
	log.Fatal(http.ListenAndServe(":8080", nil))
}