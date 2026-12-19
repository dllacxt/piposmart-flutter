package main

import (
	"net/http"
	"slices"
	"strconv"
	"strings"
	"unicode/utf8"
)

var states = []string{"Diterima", "Diproses", "Siap diambil", "Selesai"}
var services = []string{"Cuci setrika", "Cuci kering", "Setrika", "Bed cover", "Sepatu"}

type Item struct {
	ID       int    `json:"id"`
	Customer string `json:"customer"`
	Service  string `json:"service"`
	Quantity int    `json:"quantity"`
	Price    int    `json:"price"`
	Status   string `json:"status"`
	Paid     bool   `json:"paid"`
	Created  int64  `json:"created"`
	Due      int64  `json:"due"`
}

func (i Item) valid() bool {
	return utf8.RuneCountInString(i.Customer) >= 2 && utf8.RuneCountInString(i.Customer) <= 80 && slices.Contains(services, i.Service) && slices.Contains(states, i.Status) && i.Quantity > 0 && i.Quantity <= 999 && i.Price > 0 && i.Price <= 10000000 && i.Due >= 946684800 && i.Due < 4102444800
}

type scanner interface{ Scan(...any) error }

func readItem(row scanner) (Item, error) {
	var i Item
	err := row.Scan(&i.ID, &i.Customer, &i.Service, &i.Quantity, &i.Price, &i.Status, &i.Paid, &i.Created, &i.Due)
	return i, err
}

const selection = "SELECT id,customer,service,quantity,price,status,paid,created,due FROM items"

func (s server) item(w http.ResponseWriter, r *http.Request, user int) {
	ctx := r.Context()
	id, err := strconv.Atoi(r.PathValue("id"))
	if r.Method != "POST" && (err != nil || id <= 0) {
		fail(w, 400, "Nomor pesanan tidak valid.")
		return
	}
	if r.Method == "DELETE" {
		res, err := s.db.ExecContext(ctx, "DELETE FROM items WHERE owner_id=? AND id=?", user, id)
		if problem(w, err) {
			return
		}
		n, _ := res.RowsAffected()
		if n == 0 {
			fail(w, 404, "Pesanan tidak ditemukan.")
			return
		}
		write(w, 204, nil)
		return
	}
	code := 200
	if r.Method == "POST" || r.Method == "PUT" {
		var i Item
		if !decode(w, r, &i) {
			return
		}
		i.Customer = strings.TrimSpace(i.Customer)
		if !i.valid() {
			fail(w, 422, "Periksa nama, layanan, jumlah, harga, status, dan estimasi.")
			return
		}
		args := []any{i.Customer, i.Service, i.Quantity, i.Price, i.Status, i.Paid, i.Due, user}
		if r.Method == "POST" {
			res, err := s.db.ExecContext(ctx, "INSERT INTO items(customer,service,quantity,price,status,paid,due,owner_id,created) VALUES(?,?,?,?,?,?,?,?,UNIX_TIMESTAMP())", args...)
			if problem(w, err) {
				return
			}
			newID, _ := res.LastInsertId()
			id = int(newID)
			code = 201
		} else {
			_, err := s.db.ExecContext(ctx, "UPDATE items SET customer=?,service=?,quantity=?,price=?,status=?,paid=?,due=? WHERE owner_id=? AND id=?", append(args, id)...)
			if problem(w, err) {
				return
			}
		}
	}
	i, err := readItem(s.db.QueryRowContext(ctx, selection+" WHERE owner_id=? AND id=?", user, id))
	if !problem(w, err) {
		write(w, code, i)
	}
}

func (s server) list(w http.ResponseWriter, r *http.Request, user int) {
	q := r.URL.Query()
	page := 1
	if q.Has("page") {
		page, _ = strconv.Atoi(q.Get("page"))
	}
	if page < 1 || page > 100000 || len(q.Get("q")) > 320 {
		fail(w, 400, "Parameter pencarian tidak valid.")
		return
	}
	where := " WHERE owner_id=?"
	args := []any{user}
	if term := strings.TrimSpace(q.Get("q")); term != "" {
		where += " AND (LOCATE(?,customer)>0 OR LOCATE(?,service)>0 OR LOCATE(?,CONCAT('TR/',LPAD(id,GREATEST(5,LENGTH(id)),'0')))>0)"
		args = append(args, term, term, term)
	}
	if state := q.Get("status"); state != "" {
		if !slices.Contains(states, state) {
			fail(w, 400, "Status tidak valid.")
			return
		}
		where += " AND status=?"
		args = append(args, state)
	}
	switch q.Get("filter") {
	case "late":
		where += " AND due<UNIX_TIMESTAMP() AND status<>'Selesai'"
	case "open":
		where += " AND due>=UNIX_TIMESTAMP() AND status<>'Selesai'"
	case "paid":
		where += " AND paid=1"
	case "unpaid":
		where += " AND paid=0"
	case "":
	default:
		fail(w, 400, "Filter tidak valid.")
		return
	}
	order := "created DESC,id DESC"
	if q.Get("sort") == "due" {
		order = "due ASC,id ASC"
	}
	var count int
	if problem(w, s.db.QueryRowContext(r.Context(), "SELECT COUNT(*) FROM items"+where, args...).Scan(&count)) {
		return
	}
	const size = 8
	rows, err := s.db.QueryContext(r.Context(), selection+where+" ORDER BY "+order+" LIMIT ? OFFSET ?", append(args, size, (page-1)*size)...)
	if problem(w, err) {
		return
	}
	defer rows.Close()
	items := []Item{}
	for rows.Next() {
		i, err := readItem(rows)
		if problem(w, err) {
			return
		}
		items = append(items, i)
	}
	if !problem(w, rows.Err()) {
		write(w, 200, object{"items": items, "total": count, "pages": (count + size - 1) / size, "page": page})
	}
}
func (s server) dashboard(w http.ResponseWriter, r *http.Request, user int) {
	var name, outlet, role, email string
	if problem(w, s.db.QueryRowContext(r.Context(), "SELECT name,outlet,role,email FROM users WHERE id=?", user).Scan(&name, &outlet, &role, &email)) {
		return
	}
	var revenue, paid, total, customers, late int64
	var counts [4]int64
	err := s.db.QueryRowContext(r.Context(), `SELECT COALESCE(SUM(price*quantity),0), COALESCE(SUM(IF(paid,price*quantity,0)),0),
 COUNT(*), COUNT(DISTINCT customer), COUNT(IF(due<UNIX_TIMESTAMP() AND status<>'Selesai',1,NULL)),
 COUNT(IF(status='Diterima',1,NULL)), COUNT(IF(status='Diproses',1,NULL)),
 COUNT(IF(status='Siap diambil',1,NULL)), COUNT(IF(status='Selesai',1,NULL)) FROM items WHERE owner_id=?`, user).Scan(&revenue, &paid, &total, &customers, &late, &counts[0], &counts[1], &counts[2], &counts[3])
	if problem(w, err) {
		return
	}
	var expenses int64
	if problem(w, s.db.QueryRowContext(r.Context(), "SELECT COALESCE(SUM(amount),0) FROM expenses WHERE owner_id=?", user).Scan(&expenses)) {
		return
	}
	write(w, 200, object{"name": name, "outlet": outlet, "email": email, "role": role, "total": total, "customers": customers, "late": late, "open": total - counts[3] - late, "revenue": revenue, "paid": paid, "expenses": expenses, "counts": counts, "states": states, "services": services})
}
