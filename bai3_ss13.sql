CREATE DATABASE RikkeiClinicDB;
USE RikkeiClinicDB;

CREATE TABLE Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT NOT NULL,
    old_price DECIMAL(18,2) NOT NULL,
    new_price DECIMAL(18,2) NOT NULL,
    change_type VARCHAR(20) NOT NULL,
    difference_amount DECIMAL(18,2) NOT NULL,
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (medicine_id) REFERENCES Medicines(medicine_id)
);
-- PHÂN TÍCH LOGIC

/*
1. Trigger sử dụng BEFORE UPDATE
   để kiểm tra dữ liệu mới trước khi cập nhật.

2. Nếu giá mới <= 0
   => chặn ngay bằng SIGNAL.

3. Nếu giá thay đổi:
   - NEW.price > OLD.price
       => TĂNG GIÁ
       => chênh lệch = NEW.price - OLD.price

   - NEW.price < OLD.price
       => GIẢM GIÁ
       => chênh lệch = OLD.price - NEW.price

4. Nếu giá không đổi
   => không sinh log.
*/
-- XÓA TRIGGER 
DROP TRIGGER IF EXISTS Before_Update_Medicine_Price;
DROP TRIGGER IF EXISTS After_Update_Medicine_Price;

-- TRIGGER 1: CHẶN GIÁ KHÔNG HỢP LỆ
DELIMITER //
CREATE TRIGGER Before_Update_Medicine_Price
BEFORE UPDATE ON Medicines
FOR EACH ROW
BEGIN
    -- Chỉ kiểm tra khi giá bị thay đổi
    IF NEW.price <> OLD.price THEN
        -- Giá mới phải lớn hơn 0
        IF NEW.price <= 0 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Loi: Gia thuoc moi khong hop le';
        END IF;
    END IF;
END//

DELIMITER ;

-- TRIGGER 2: GHI LOG BIẾN ĐỘNG GIÁ

DELIMITER //

CREATE TRIGGER After_Update_Medicine_Price
AFTER UPDATE ON Medicines
FOR EACH ROW
BEGIN
    -- Chỉ ghi log khi giá thay đổi
    IF NEW.price <> OLD.price THEN
        -- Trường hợp tăng giá
        IF NEW.price > OLD.price THEN

            INSERT INTO Price_Changes_Log(medicine_id,old_price,new_price,change_type,difference_amount)
            VALUES(OLD.medicine_id,OLD.price,NEW.price,'TANG GIA',NEW.price - OLD.price);
        END IF;
        -- Trường hợp giảm giá
        IF NEW.price < OLD.price THEN
            INSERT INTO Price_Changes_Log(medicine_id,old_price,new_price,change_type,difference_amount)
            VALUES(OLD.medicine_id,OLD.price,NEW.price,'GIAM GIA',OLD.price - NEW.price);
        END IF;
    END IF;
END//

DELIMITER ;
-- KIỂM THỬ

-- Xem dữ liệu ban đầu
SELECT * FROM Medicines;

-- TEST 1: TĂNG GIÁ HỢP LỆ
UPDATE Medicines
SET price = 20000
WHERE medicine_id = 1;
-- TEST 2: GIẢM GIÁ HỢP LỆ

UPDATE Medicines
SET price = 12000
WHERE medicine_id = 1;
-- TEST 3: CẬP NHẬT TỒN KHO
-- GIÁ KHÔNG ĐỔI -> KHÔNG SINH LOG

UPDATE Medicines
SET stock = 300
WHERE medicine_id = 1;

-- TEST 4: NHẬP GIÁ ÂM
-- PHẢI BỊ CHẶN

UPDATE Medicines
SET price = -5000
WHERE medicine_id = 2;

-- KIỂM TRA LOG
SELECT * FROM Price_Changes_Log;
-- KIỂM TRA DỮ LIỆU THUỐC
SELECT * FROM Medicines;