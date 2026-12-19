package main

import (
	"net/http"
	"strconv"
	"strings"
	"unicode/utf8"
)

func (s server) customers(w http.ResponseWriter, r *http.Request, user int) {
	rows, err := s.db.QueryContext(r.Context(), `SELECT customer,COUNT(*),COALESCE(SUM(quantity*price),0) FROM items WHERE owner_id=? GROUP BY customer ORDER BY customer LIMIT 500`, user)
	if problem(w, err) {
		return
	}
	defer rows.Close()
	list := []object{}
	for rows.Next() {
		var name string
		var count, total int64
		if problem(w, rows.Scan(&name, &count, &total)) {
			return
		}
		list = append(list, object{"name": name, "count": count, "total": total})
	}
	if !problem(w, rows.Err()) {
		write(w, 200, object{"customers": list})
	}
}
func (s server) services(w http.ResponseWriter, r *http.Request, user int) {
	rows, err := s.db.QueryContext(r.Context(), `SELECT service,COUNT(*),COALESCE(SUM(quantity*price),0) FROM items WHERE owner_id=? GROUP BY service`, user)
	if problem(w, err) {
		return
	}
	defer rows.Close()
	counts := map[string]object{}
	for rows.Next() {
		var name string
		var count, total int64
		if problem(w, rows.Scan(&name, &count, &total)) {
			return
		}
		counts[name] = object{"name": name, "count": count, "total": total}
	}
	if problem(w, rows.Err()) {
		return
	}
	list := []object{}
	for _, name := range services {
		entry, ok := counts[name]
		if !ok {
			entry = object{"name": name, "count": 0, "total": 0}
		}
		list = append(list, entry)
	}
	write(w, 200, object{"services": list})
}
func validText(v string, max int) bool { n := utf8.RuneCountInString(v); return n >= 2 && n <= max }
func rowID(r *http.Request) int {
	id, err := strconv.Atoi(r.PathValue("id"))
	if err != nil || id <= 0 {
		return 0
	}
	return id
}
func changed(w http.ResponseWriter, resCount int64, err error) bool {
	if problem(w, err) {
		return false
	}
	if resCount == 0 {
		fail(w, 404, "Data tidak ditemukan.")
		return false
	}
	return true
}
func (s server) employees(w http.ResponseWriter, r *http.Request, user int) {
	ctx := r.Context()
	if r.Method == "GET" {
		rows, err := s.db.QueryContext(ctx, "SELECT id,name,position,phone,created FROM employees WHERE owner_id=? ORDER BY name,id LIMIT 500", user)
		if problem(w, err) {
			return
		}
		defer rows.Close()
		list := []object{}
		for rows.Next() {
			var id int
			var name, position, phone string
			var created int64
			if problem(w, rows.Scan(&id, &name, &position, &phone, &created)) {
				return
			}
			list = append(list, object{"id": id, "name": name, "position": position, "phone": phone, "created": created})
		}
		if !problem(w, rows.Err()) {
			write(w, 200, object{"employees": list})
		}
		return
	}
	id := rowID(r)
	if r.Method != "POST" && id == 0 {
		fail(w, 400, "Nomor data tidak valid.")
		return
	}
	if r.Method == "DELETE" {
		res, err := s.db.ExecContext(ctx, "DELETE FROM employees WHERE owner_id=? AND id=?", user, id)
		if problem(w, err) {
			return
		}
		n, err := res.RowsAffected()
		if changed(w, n, err) {
			write(w, 204, nil)
		}
		return
	}
	var i struct {
		Name     string `json:"name"`
		Position string `json:"position"`
		Phone    string `json:"phone"`
	}
	if !decode(w, r, &i) {
		return
	}
	i.Name = strings.TrimSpace(i.Name)
	i.Position = strings.TrimSpace(i.Position)
	i.Phone = strings.TrimSpace(i.Phone)
	if !validText(i.Name, 100) || !validText(i.Position, 60) || utf8.RuneCountInString(i.Phone) > 30 {
		fail(w, 422, "Periksa nama, posisi, dan nomor telepon.")
		return
	}
	if r.Method == "POST" {
		res, err := s.db.ExecContext(ctx, "INSERT INTO employees(owner_id,name,position,phone,created) VALUES(?,?,?,?,UNIX_TIMESTAMP())", user, i.Name, i.Position, i.Phone)
		if problem(w, err) {
			return
		}
		id64, err := res.LastInsertId()
		if !problem(w, err) {
			write(w, 201, object{"id": id64})
		}
		return
	}
	res, err := s.db.ExecContext(ctx, "UPDATE employees SET name=?,position=?,phone=? WHERE owner_id=? AND id=?", i.Name, i.Position, i.Phone, user, id)
	if problem(w, err) {
		return
	}
	_ = res
	var exists int
	if problem(w, s.db.QueryRowContext(ctx, "SELECT 1 FROM employees WHERE owner_id=? AND id=?", user, id).Scan(&exists)) {
		return
	}
	write(w, 200, object{"id": id})
}
func (s server) expenses(w http.ResponseWriter, r *http.Request, user int) {
	ctx := r.Context()
	if r.Method == "GET" {
		rows, err := s.db.QueryContext(ctx, "SELECT id,description,amount,created FROM expenses WHERE owner_id=? ORDER BY created DESC,id DESC LIMIT 500", user)
		if problem(w, err) {
			return
		}
		defer rows.Close()
		list := []object{}
		var total int64
		for rows.Next() {
			var id int
			var name string
			var amount, created int64
			if problem(w, rows.Scan(&id, &name, &amount, &created)) {
				return
			}
			total += amount
			list = append(list, object{"id": id, "description": name, "amount": amount, "created": created})
		}
		if problem(w, rows.Err()) {
			return
		}
		rows.Close()
		if problem(w, s.db.QueryRowContext(ctx, "SELECT COALESCE(SUM(amount),0) FROM expenses WHERE owner_id=?", user).Scan(&total)) {
			return
		}
		write(w, 200, object{"expenses": list, "total": total})
		return
	}
	id := rowID(r)
	if r.Method != "POST" && id == 0 {
		fail(w, 400, "Nomor data tidak valid.")
		return
	}
	if r.Method == "DELETE" {
		res, err := s.db.ExecContext(ctx, "DELETE FROM expenses WHERE owner_id=? AND id=?", user, id)
		if problem(w, err) {
			return
		}
		n, err := res.RowsAffected()
		if changed(w, n, err) {
			write(w, 204, nil)
		}
		return
	}
	var i struct {
		Description string `json:"description"`
		Amount      int    `json:"amount"`
	}
	if !decode(w, r, &i) {
		return
	}
	i.Description = strings.TrimSpace(i.Description)
	if !validText(i.Description, 100) || i.Amount < 1 || i.Amount > 100000000 {
		fail(w, 422, "Periksa keterangan dan jumlah pengeluaran.")
		return
	}
	if r.Method == "POST" {
		res, err := s.db.ExecContext(ctx, "INSERT INTO expenses(owner_id,description,amount,created) VALUES(?,?,?,UNIX_TIMESTAMP())", user, i.Description, i.Amount)
		if problem(w, err) {
			return
		}
		id64, err := res.LastInsertId()
		if !problem(w, err) {
			write(w, 201, object{"id": id64})
		}
		return
	}
	_, err := s.db.ExecContext(ctx, "UPDATE expenses SET description=?,amount=? WHERE owner_id=? AND id=?", i.Description, i.Amount, user, id)
	if problem(w, err) {
		return
	}
	var exists int
	if problem(w, s.db.QueryRowContext(ctx, "SELECT 1 FROM expenses WHERE owner_id=? AND id=?", user, id).Scan(&exists)) {
		return
	}
	write(w, 200, object{"id": id})
}
