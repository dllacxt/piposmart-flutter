package main

import (
	"golang.org/x/crypto/bcrypt"
	"net/http"
	"strings"
	"unicode/utf8"
)

func (s server) updateProfile(w http.ResponseWriter, r *http.Request, user int) {
	var input struct {
		Name   string `json:"name"`
		Outlet string `json:"outlet"`
	}
	if !decode(w, r, &input) {
		return
	}
	input.Name = strings.TrimSpace(input.Name)
	input.Outlet = strings.TrimSpace(input.Outlet)
	if utf8.RuneCountInString(input.Name) < 2 || utf8.RuneCountInString(input.Name) > 100 || utf8.RuneCountInString(input.Outlet) < 2 || utf8.RuneCountInString(input.Outlet) > 100 {
		fail(w, 422, "Nama dan outlet harus terdiri dari 2–100 karakter.")
		return
	}
	_, err := s.db.ExecContext(r.Context(), "UPDATE users SET name=?,outlet=? WHERE id=?", input.Name, input.Outlet, user)
	if !problem(w, err) {
		write(w, 200, object{"message": "Profil diperbarui."})
	}
}

func (s server) updatePassword(w http.ResponseWriter, r *http.Request, user int) {
	var input struct {
		Current string `json:"current"`
		New     string `json:"new"`
	}
	if !decode(w, r, &input) {
		return
	}
	if len(input.New) < 12 || len(input.New) > 72 || len(input.Current) > 72 {
		fail(w, 422, "Kata sandi baru harus 12–72 byte.")
		return
	}
	var hash string
	if problem(w, s.db.QueryRowContext(r.Context(), "SELECT password_hash FROM users WHERE id=?", user).Scan(&hash)) {
		return
	}
	if bcrypt.CompareHashAndPassword([]byte(hash), []byte(input.Current)) != nil {
		fail(w, 422, "Kata sandi saat ini salah.")
		return
	}
	next, err := bcrypt.GenerateFromPassword([]byte(input.New), bcrypt.DefaultCost)
	if err != nil {
		fail(w, 500, "Kata sandi belum dapat diperbarui.")
		return
	}
	res, err := s.db.ExecContext(r.Context(), "UPDATE users SET password_hash=?,session_version=session_version+1 WHERE id=? AND password_hash=?", string(next), user, hash)
	if problem(w, err) {
		return
	}
	n, err := res.RowsAffected()
	if problem(w, err) {
		return
	}
	if n != 1 {
		fail(w, 409, "Kata sandi sudah berubah. Silakan masuk kembali.")
		return
	}
	write(w, 200, object{"message": "Kata sandi diperbarui. Silakan masuk kembali."})
}
