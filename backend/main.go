package main

import (
	"database/sql"
	"embed"
	"encoding/json"
	"errors"
	"io"
	"log"
	"net"
	"net/http"
	"os"
	"strings"
	"sync"
	"time"

	_ "github.com/go-sql-driver/mysql"
	"github.com/golang-jwt/jwt/v5"
	"golang.org/x/crypto/bcrypt"
)

//go:embed db/migrations/*.sql
var migrations embed.FS

type server struct {
	db  *sql.DB
	key []byte
}
type object map[string]any
type session struct {
	User    int
	Version int
	jwt.RegisteredClaims
}

func env(name, fallback string) string {
	if v := os.Getenv(name); v != "" {
		return v
	}
	return fallback
}
func main() {
	key := []byte(os.Getenv("JWT_SECRET"))
	if len(key) < 32 {
		log.Fatal("JWT_SECRET minimal 32 byte")
	}
	db, err := sql.Open("mysql", os.Getenv("DB_DSN"))
	if err != nil {
		log.Fatal(err)
	}
	db.SetMaxOpenConns(8)
	if err = db.Ping(); err != nil {
		log.Fatal(err)
	}
	if os.Getenv("AUTO_MIGRATE") == "1" {
		for _, path := range []string{"db/migrations/001_init.sql", "db/migrations/002_operational.sql"} {
			data, err := migrations.ReadFile(path)
			if err != nil {
				log.Fatal(err)
			}
			for _, statement := range strings.Split(string(data), ";") {
				if strings.TrimSpace(statement) != "" {
					if _, err := db.Exec(statement); err != nil {
						log.Fatal("migrasi database: ", err)
					}
				}
			}
		}
	}
	if len(os.Args) > 1 && os.Args[1] == "create-owner" {
		if err := createOwner(db); err != nil {
			log.Fatal(err)
		}
		log.Println("Akun pemilik dibuat")
		return
	}
	s := server{db, key}
	addr := env("ADDR", "127.0.0.1:8787")
	log.Println("Piposmart", addr)
	srv := http.Server{Addr: addr, Handler: s.routes(), ReadHeaderTimeout: 5 * time.Second, ReadTimeout: 10 * time.Second, WriteTimeout: 15 * time.Second}
	log.Fatal(srv.ListenAndServe())
}

func write(w http.ResponseWriter, code int, data any) {
	w.Header().Set("Content-Type", "application/json")
	w.Header().Set("Cache-Control", "no-store")
	w.WriteHeader(code)
	if data != nil {
		json.NewEncoder(w).Encode(data)
	}
}
func fail(w http.ResponseWriter, code int, message string) { write(w, code, object{"error": message}) }
func problem(w http.ResponseWriter, err error) bool {
	if err == nil {
		return false
	}
	if errors.Is(err, sql.ErrNoRows) {
		fail(w, 404, "Data tidak ditemukan.")
	} else {
		log.Println("database:", err)
		fail(w, 500, "Data belum bisa diakses. Silakan coba lagi.")
	}
	return true
}
func decode(w http.ResponseWriter, r *http.Request, v any) bool {
	d := json.NewDecoder(http.MaxBytesReader(w, r.Body, 8192))
	d.DisallowUnknownFields()
	if d.Decode(v) != nil || d.Decode(new(any)) != io.EOF {
		fail(w, 400, "Format data tidak valid.")
		return false
	}
	return true
}

func (s server) routes() http.Handler {
	mux := http.NewServeMux()
	limiter := &loginLimiter{entries: make(map[string]attempt)}
	mux.HandleFunc("POST /login", s.login)
	mux.HandleFunc("POST /register", s.register)
	mux.HandleFunc("POST /logout", s.auth(s.logout))
	mux.HandleFunc("PUT /profile", s.auth(s.updateProfile))
	mux.HandleFunc("PUT /password", s.auth(s.updatePassword))
	mux.HandleFunc("GET /dashboard", s.auth(s.dashboard))
	mux.HandleFunc("GET /customers", s.auth(s.customers))
	mux.HandleFunc("GET /services", s.auth(s.services))
	for _, method := range []string{"GET", "POST"} {
		mux.HandleFunc(method+" /employees", s.auth(s.employees))
		mux.HandleFunc(method+" /expenses", s.auth(s.expenses))
	}
	for _, method := range []string{"PUT", "DELETE"} {
		mux.HandleFunc(method+" /employees/{id}", s.auth(s.employees))
		mux.HandleFunc(method+" /expenses/{id}", s.auth(s.expenses))
	}
	mux.HandleFunc("GET /items", s.auth(s.list))
	mux.HandleFunc("POST /items", s.auth(s.item))
	for _, method := range []string{"GET", "PUT", "DELETE"} {
		mux.HandleFunc(method+" /items/{id}", s.auth(s.item))
	}
	if dir := os.Getenv("WEB_DIR"); dir != "" {
		mux.Handle("GET /", http.FileServer(http.Dir(dir)))
	}
	origin := env("WEB_ORIGIN", "http://localhost:8080")
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("X-Content-Type-Options", "nosniff")
		w.Header().Set("Referrer-Policy", "no-referrer")
		w.Header().Set("X-Frame-Options", "DENY")
		if r.Method == http.MethodGet && (r.URL.Path == "/" || r.URL.Path == "/index.html" || r.URL.Path == "/flutter_bootstrap.js" || r.URL.Path == "/main.dart.js" || r.URL.Path == "/flutter_service_worker.js") {
			w.Header().Set("Cache-Control", "no-cache")
		}
		if r.Method == "POST" && (r.URL.Path == "/login" || r.URL.Path == "/register") && !limiter.allow(r.RemoteAddr, time.Now()) {
			w.Header().Set("Retry-After", "60")
			fail(w, 429, "Terlalu banyak percobaan. Coba lagi nanti.")
			return
		}
		if r.Header.Get("Origin") == origin {
			w.Header().Set("Access-Control-Allow-Origin", origin)
			w.Header().Set("Vary", "Origin")
		}
		if r.Method == "OPTIONS" {
			w.Header().Set("Access-Control-Allow-Headers", "Content-Type, Authorization")
			w.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
			w.WriteHeader(204)
			return
		}
		mux.ServeHTTP(w, r)
	})
}

type attempt struct {
	count int
	until time.Time
}
type loginLimiter struct {
	mu      sync.Mutex
	entries map[string]attempt
}

func (l *loginLimiter) allow(remote string, now time.Time) bool {
	host, _, err := net.SplitHostPort(remote)
	if err != nil {
		host = remote
	}
	l.mu.Lock()
	defer l.mu.Unlock()
	for key, value := range l.entries {
		if now.After(value.until) {
			delete(l.entries, key)
		}
	}
	if len(l.entries) >= 10000 {
		if _, ok := l.entries[host]; !ok {
			return false
		}
	}
	a := l.entries[host]
	if a.until.IsZero() {
		a.until = now.Add(time.Minute)
	}
	a.count++
	l.entries[host] = a
	return a.count <= 10
}

func (s server) login(w http.ResponseWriter, r *http.Request) {
	var body struct{ Email, Password string }
	if !decode(w, r, &body) {
		return
	}
	email := strings.TrimSpace(strings.ToLower(body.Email))
	if !strings.Contains(email, "@") || len(email) > 150 || len(body.Password) < 8 || len(body.Password) > 72 {
		fail(w, 422, "Periksa email dan kata sandi.")
		return
	}
	var c session
	var hash string
	err := s.db.QueryRowContext(r.Context(), "SELECT id,session_version,password_hash FROM users WHERE email=?", email).Scan(&c.User, &c.Version, &hash)
	if err != nil && !errors.Is(err, sql.ErrNoRows) {
		problem(w, err)
		return
	}
	if errors.Is(err, sql.ErrNoRows) {
		hash = "$2b$12$jLWog8NJZMdoEekYnt2Ld.JgosKe9/6kOIlWPM6UWshInXdSuHQ8W"
	}
	passwordErr := bcrypt.CompareHashAndPassword([]byte(hash), []byte(body.Password))
	if err != nil || passwordErr != nil {
		fail(w, 401, "Email atau kata sandi salah.")
		return
	}
	c.ExpiresAt = jwt.NewNumericDate(time.Now().Add(8 * time.Hour))
	token, err := jwt.NewWithClaims(jwt.SigningMethodHS256, c).SignedString(s.key)
	if err != nil {
		fail(w, 500, "Gagal membuat sesi.")
		return
	}
	write(w, 200, object{"token": token})
}
func (s server) auth(next func(http.ResponseWriter, *http.Request, int)) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		raw, ok := strings.CutPrefix(r.Header.Get("Authorization"), "Bearer ")
		var c session
		_, err := jwt.ParseWithClaims(raw, &c, func(t *jwt.Token) (any, error) { return s.key, nil }, jwt.WithValidMethods([]string{"HS256"}), jwt.WithExpirationRequired())
		if !ok || err != nil {
			fail(w, 401, "Silakan masuk kembali.")
			return
		}
		var version int
		err = s.db.QueryRowContext(r.Context(), "SELECT session_version FROM users WHERE id=?", c.User).Scan(&version)
		if err != nil && !errors.Is(err, sql.ErrNoRows) {
			problem(w, err)
			return
		}
		if err != nil || version != c.Version {
			fail(w, 401, "Sesi telah berakhir.")
			return
		}
		next(w, r, c.User)
	}
}
func (s server) logout(w http.ResponseWriter, r *http.Request, user int) {
	_, err := s.db.ExecContext(r.Context(), "UPDATE users SET session_version=session_version+1 WHERE id=?", user)
	if !problem(w, err) {
		write(w, 204, nil)
	}
}
