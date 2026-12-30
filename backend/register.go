package main

import (
	"errors"
	"net/http"
	"net/mail"
	"strings"
	"unicode/utf8"

	"github.com/go-sql-driver/mysql"
	"golang.org/x/crypto/bcrypt"
)

type registration struct {
	Name     string `json:"name"`
	Outlet   string `json:"outlet"`
	Email    string `json:"email"`
	Password string `json:"password"`
}

func (a *registration) valid() bool {
	a.Name = strings.TrimSpace(a.Name)
	a.Outlet = strings.TrimSpace(a.Outlet)
	a.Email = strings.ToLower(strings.TrimSpace(a.Email))
	address, err := mail.ParseAddress(a.Email)
	return err == nil && address.Address == a.Email && address.Name == "" && strings.Contains(a.Email, "@") && len(a.Email) <= 150 &&
		utf8.RuneCountInString(a.Name) >= 2 && utf8.RuneCountInString(a.Name) <= 100 &&
		utf8.RuneCountInString(a.Outlet) >= 2 && utf8.RuneCountInString(a.Outlet) <= 100 &&
		len(a.Password) >= 12 && len(a.Password) <= 72
}

func (s server) register(w http.ResponseWriter, r *http.Request) {
	var a registration
	if !decode(w, r, &a) {
		return
	}
	if !a.valid() {
		fail(w, 422, "Periksa nama, outlet, email, dan kata sandi (12–72 byte).")
		return
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(a.Password), 12)
	if err != nil {
		fail(w, 500, "Pendaftaran belum berhasil. Coba lagi.")
		return
	}
	_, err = s.db.ExecContext(r.Context(), "INSERT INTO users (email, password_hash, name, outlet) VALUES (?, ?, ?, ?)", a.Email, string(hash), a.Name, a.Outlet)
	var mysqlErr *mysql.MySQLError
	if errors.As(err, &mysqlErr) && mysqlErr.Number == 1062 {
		fail(w, 409, "Email sudah terdaftar. Silakan masuk.")
		return
	}
	if problem(w, err) {
		return
	}
	write(w, 201, object{"message": "Akun berhasil dibuat. Silakan masuk."})
}
