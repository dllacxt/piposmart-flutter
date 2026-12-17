INSERT INTO users(id,email,password_hash,name,outlet) VALUES
(1,'owner@example.com','$2b$12$jLWog8NJZMdoEekYnt2Ld.JgosKe9/6kOIlWPM6UWshInXdSuHQ8W','Mario Wicaksono','Mewing Laundry');

INSERT INTO items(owner_id,customer,service,quantity,price,status,paid,created,due) VALUES
(1,'Bunda Ama','Cuci setrika',5,10000,'Diterima',1,UNIX_TIMESTAMP()-12600,UNIX_TIMESTAMP()+86400-0),
(1,'Dian Lestari','Cuci kering',4,8000,'Diproses',0,UNIX_TIMESTAMP()-25200,UNIX_TIMESTAMP()+86400-11000),
(1,'Anisa Putri','Setrika',6,6000,'Siap diambil',1,UNIX_TIMESTAMP()-37800,UNIX_TIMESTAMP()+86400-22000),
(1,'Yusuf Ramadhan','Bed cover',2,35000,'Diterima',1,UNIX_TIMESTAMP()-50400,UNIX_TIMESTAMP()+86400-33000),
(1,'Rendra Wijaya','Sepatu',1,45000,'Selesai',0,UNIX_TIMESTAMP()-63000,UNIX_TIMESTAMP()+86400-44000),
(1,'Fira Amelia','Cuci setrika',5,10000,'Diterima',1,UNIX_TIMESTAMP()-75600,UNIX_TIMESTAMP()+86400-55000),
(1,'Maya Kartika','Cuci kering',4,8000,'Diproses',1,UNIX_TIMESTAMP()-88200,UNIX_TIMESTAMP()+86400-66000),
(1,'Indah Sari','Setrika',6,6000,'Siap diambil',0,UNIX_TIMESTAMP()-100800,UNIX_TIMESTAMP()+86400-77000),
(1,'Bagas Putra','Bed cover',2,35000,'Diterima',1,UNIX_TIMESTAMP()-113400,UNIX_TIMESTAMP()+86400-88000),
(1,'Ratna Dewi','Sepatu',1,45000,'Selesai',1,UNIX_TIMESTAMP()-126000,UNIX_TIMESTAMP()+86400-99000),
(1,'Joko Santoso','Cuci setrika',5,10000,'Diterima',0,UNIX_TIMESTAMP()-138600,UNIX_TIMESTAMP()+86400-110000),
(1,'Rina Astuti','Cuci kering',4,8000,'Diproses',1,UNIX_TIMESTAMP()-151200,UNIX_TIMESTAMP()+86400-121000),
(1,'Agus Pratama','Setrika',6,6000,'Siap diambil',1,UNIX_TIMESTAMP()-163800,UNIX_TIMESTAMP()+86400-132000),
(1,'Nadia Putri','Bed cover',2,35000,'Diterima',0,UNIX_TIMESTAMP()-176400,UNIX_TIMESTAMP()+86400-143000),
(1,'Rio Adrian','Sepatu',1,45000,'Selesai',1,UNIX_TIMESTAMP()-189000,UNIX_TIMESTAMP()+86400-154000),
(1,'Alif Nugraha','Cuci setrika',5,10000,'Diterima',1,UNIX_TIMESTAMP()-201600,UNIX_TIMESTAMP()+86400-165000),
(1,'Anita Putri','Cuci kering',4,8000,'Diproses',0,UNIX_TIMESTAMP()-214200,UNIX_TIMESTAMP()+86400-176000),
(1,'Wahyu Setiawan','Setrika',6,6000,'Siap diambil',1,UNIX_TIMESTAMP()-226800,UNIX_TIMESTAMP()+86400-187000),
(1,'Nisa Zahra','Bed cover',2,35000,'Diterima',1,UNIX_TIMESTAMP()-239400,UNIX_TIMESTAMP()+86400-198000),
(1,'Mila Ayu','Sepatu',1,45000,'Selesai',0,UNIX_TIMESTAMP()-252000,UNIX_TIMESTAMP()+86400-209000);
