CREATE TABLE IF NOT EXISTS employees (
  id INT PRIMARY KEY AUTO_INCREMENT,
  owner_id INT NOT NULL,
  name VARCHAR(100) NOT NULL,
  position VARCHAR(60) NOT NULL,
  phone VARCHAR(30) NOT NULL DEFAULT '',
  created BIGINT NOT NULL,
  FOREIGN KEY (owner_id) REFERENCES users(id),
  INDEX employees_owner (owner_id)
);
CREATE TABLE IF NOT EXISTS expenses (
  id INT PRIMARY KEY AUTO_INCREMENT,
  owner_id INT NOT NULL,
  description VARCHAR(100) NOT NULL,
  amount INT NOT NULL CHECK (amount BETWEEN 1 AND 100000000),
  created BIGINT NOT NULL,
  FOREIGN KEY (owner_id) REFERENCES users(id),
  INDEX expenses_owner (owner_id, created)
);
