CREATE TABLE IF NOT EXISTS users (
  id INT PRIMARY KEY AUTO_INCREMENT,
  email VARCHAR(150) NOT NULL UNIQUE,
  password_hash VARCHAR(80) NOT NULL,
  name VARCHAR(100) NOT NULL,
  outlet VARCHAR(100) NOT NULL,
  role VARCHAR(30) NOT NULL DEFAULT 'Owner',
  session_version INT NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS items (
  id INT PRIMARY KEY AUTO_INCREMENT,
  owner_id INT NOT NULL,
  customer VARCHAR(80) NOT NULL,
  service VARCHAR(50) NOT NULL,
  quantity INT NOT NULL CHECK(quantity BETWEEN 1 AND 999),
  price INT NOT NULL CHECK(price BETWEEN 1 AND 10000000),
  status ENUM('Diterima','Diproses','Siap diambil','Selesai') NOT NULL,
  paid BOOLEAN NOT NULL,
  created BIGINT NOT NULL,
  due BIGINT NOT NULL,
  FOREIGN KEY (owner_id) REFERENCES users(id),
  INDEX by_date(owner_id, created),
  INDEX by_status(owner_id, status, due)
);
