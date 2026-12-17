package main

import (
	"database/sql"
	"encoding/json"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
)

func TestOrderLifecycle(t *testing.T) {
	dsn := os.Getenv("TEST_DSN")
	if dsn == "" {
		t.Skip("set TEST_DSN to a seeded test database")
	}
	db, err := sql.Open("mysql", dsn)
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	s := server{db, []byte("key-used-only-by-the-test-server")}
	handler := s.routes()
	var token string
	request := func(method, path, body string, status int) object {
		t.Helper()
		req := httptest.NewRequest(method, path, strings.NewReader(body))
		if token != "" {
			req.Header.Set("Authorization", "Bearer "+token)
		}
		rec := httptest.NewRecorder()
		handler.ServeHTTP(rec, req)
		if rec.Code != status {
			t.Fatalf("%s %s expected %d, got %d: %s", method, path, status, rec.Code, rec.Body.String())
		}
		var data object
		if status != 204 {
			if err := json.Unmarshal(rec.Body.Bytes(), &data); err != nil {
				t.Fatal(err)
			}
		}
		return data
	}
	token = request("POST", "/login", `{"email":"owner@example.com","password":"PipoDemo!26"}`, 200)["token"].(string)
	before := request("GET", "/dashboard", "", 200)
	row := `{"customer":"Test Lifecycle","service":"Setrika","price":7000,"quantity":2,"paid":true,"status":"Diterima","due":1893398400}`
	request("POST", "/items", "{}", 422)
	created := request("POST", "/items", row, 201)
	id, _ := json.Marshal(created["id"])
	path := "/items/" + string(id)
	defer db.Exec("DELETE FROM items WHERE id=? AND customer='Test Lifecycle'", created["id"])
	if request("GET", path, "", 200)["customer"] != "Test Lifecycle" {
		t.Fatal("wrong item")
	}
	if request("GET", "/dashboard", "", 200)["paid"].(float64) != before["paid"].(float64)+14000 {
		t.Fatal("payment not counted")
	}
	request("PUT", path, strings.Replace(row, "Diterima", "Diproses", 1), 200)
	if request("GET", "/items?q=Lifecycle&status=Diproses&filter=paid&page=1", "", 200)["total"].(float64) < 1 {
		t.Fatal("filter failure")
	}
	request("DELETE", path, "", 204)
	request("GET", path, "", 404)
	if request("GET", "/dashboard", "", 200)["revenue"] != before["revenue"] {
		t.Fatal("incorrect revenue")
	}
	request("POST", "/logout", "", 204)
	request("GET", "/items", "", 401)
}
