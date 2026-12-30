package main

import (
	"net/http/httptest"
	"strings"
	"testing"
	"time"
)

func TestItemValidation(t *testing.T) {
	i := Item{Customer: "Nina", Service: services[0], Quantity: 2, Price: 8000, Status: states[0], Due: 1800000000}
	if !i.valid() {
		t.Fatal("valid order rejected")
	}
	for _, change := range []func(*Item){
		func(i *Item) { i.Customer = "A" }, func(i *Item) { i.Price = -1 }, func(i *Item) { i.Quantity = 0 }, func(i *Item) { i.Service = "?" }, func(i *Item) { i.Status = "?" }, func(i *Item) { i.Due = 0 },
	} {
		copy := i
		change(&copy)
		if copy.valid() {
			t.Errorf("accepted invalid input %+v", copy)
		}
	}
}

func TestLoginLimiter(t *testing.T) {
	l := loginLimiter{entries: make(map[string]attempt)}
	now := time.Now()
	for i := 0; i < 10; i++ {
		if !l.allow("127.0.0.1:1234", now) {
			t.Fatal("blocked too early")
		}
	}
	if l.allow("127.0.0.1:4321", now) {
		t.Fatal("port change bypassed limit")
	}
	if !l.allow("127.0.0.2:1234", now) {
		t.Fatal("other host blocked")
	}
	if !l.allow("127.0.0.1:1234", now.Add(61*time.Second)) {
		t.Fatal("limit did not expire")
	}
}
func TestAuthBoundary(t *testing.T) {
	s := server{key: []byte("test-key")}
	for _, tc := range []struct {
		method, path, body string
		code               int
	}{
		{"GET", "/items", "", 401}, {"DELETE", "/items/1", "", 401}, {"POST", "/login", "{", 400}, {"POST", "/login", "{}", 422}, {"POST", "/register", "{}", 422}, {"OPTIONS", "/items", "", 204},
		{"GET", "/customers", "", 401}, {"GET", "/services", "", 401}, {"POST", "/employees", "{}", 401}, {"GET", "/expenses", "", 401},
	} {
		req := httptest.NewRequest(tc.method, tc.path, strings.NewReader(tc.body))
		req.Header.Set("Origin", "https://untrusted.invalid")
		w := httptest.NewRecorder()
		s.routes().ServeHTTP(w, req)
		if w.Code != tc.code || w.Header().Get("Access-Control-Allow-Origin") != "" {
			t.Errorf("%s %s got %d", tc.method, tc.path, w.Code)
		}
	}
}

func TestRegistrationValidation(t *testing.T) {
	valid := registration{Name: "Nina", Outlet: "Laundry", Email: " NINA@example.com ", Password: "a-strong-password"}
	if !valid.valid() || valid.Email != "nina@example.com" {
		t.Fatal("valid registration rejected or not normalized")
	}
	for _, change := range []func(*registration){
		func(r *registration) { r.Name = "A" },
		func(r *registration) { r.Outlet = " " },
		func(r *registration) { r.Email = "invalid" },
		func(r *registration) { r.Password = "short" },
		func(r *registration) { r.Password = strings.Repeat("x", 73) },
	} {
		copy := valid
		change(&copy)
		if copy.valid() {
			t.Fatal("invalid registration accepted")
		}
	}
}
