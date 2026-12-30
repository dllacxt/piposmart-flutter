package main

import (
	"database/sql"
	"errors"
	"os"
	"strings"

	"golang.org/x/crypto/bcrypt"
)

// createOwner is an explicit administrative operation, never an HTTP endpoint.
func createOwner(db *sql.DB) error {
	email := strings.ToLower(strings.TrimSpace(os.Getenv("OWNER_EMAIL")))
	password := os.Getenv("OWNER_PASSWORD")
	name := strings.TrimSpace(os.Getenv("OWNER_NAME"))
	outlet := strings.TrimSpace(os.Getenv("OWNER_OUTLET"))
	if !strings.Contains(email, "@") || len(email) > 150 || len(password) < 16 || len(password) > 72 || name == "" || len(name) > 100 || outlet == "" || len(outlet) > 100 {
		return errors.New("isi OWNER_EMAIL, OWNER_NAME, OWNER_OUTLET, dan OWNER_PASSWORD (16–72 byte)")
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(password), 12)
	if err != nil {
		return err
	}
	_, err = db.Exec("INSERT INTO users (email, password_hash, name, outlet) VALUES (?, ?, ?, ?)", email, string(hash), name, outlet)
	return err
}
