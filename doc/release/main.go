// Тестовий застосунок: на кожен запит відповідає своєю версією.
package main

import (
	"fmt"
	"log"
	"net/http"
)

const version = "1.0.0"

func main() {
	srv := &http.Server{
		Addr: ":8080",
		Handler: http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			log.Printf("%s %q", r.URL.Path, r.UserAgent())
			fmt.Fprintln(w, "Version: "+version)
		}),
	}
	// Без keep-alive кожен запит відкриває нове з'єднання і потрапляє на випадковий под.
	srv.SetKeepAlivesEnabled(false)
	log.Fatal(srv.ListenAndServe())
}
