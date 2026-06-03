create database seesion_07;

create schema btvn05;

set search_path to btvn05;

create table customers
(
    customer_id serial primary key,
    full_name   varchar(100),
    email       varchar(100) unique,
    city        varchar(50)
);

create table products
(
    product_id   serial primary key,
    product_name varchar(100),
    category     text[],
    price        numeric(10, 2)
);

create table orders
(
    order_id    serial primary key,
    customer_id int references customers (customer_id),
    product_id  int references products (product_id),
    order_date  date,
    quantity    int
);


--1. Thêm dữ liệu mẫu (ít nhất 5 khách hàng, 5 sản phẩm, 10 đơn hàng)
insert into customers (full_name, email, city)
values ('nguyễn văn a', 'a@gmail.com', 'hà nội'),
       ('trần thị b', 'b@gmail.com', 'hồ chí minh'),
       ('lê văn c', 'c@gmail.com', 'đà nẵng'),
       ('phạm thị d', 'd@gmail.com', 'hải phòng'),
       ('vũ văn e', 'e@gmail.com', 'cần thơ');

insert into products (product_name, category, price)
values ('laptop dell xps', array ['electronics', 'computers'], 1500.00),
       ('chuột logitech mx', array ['electronics', 'accessories'], 80.00),
       ('bàn phím cơ', array ['electronics', 'accessories'], 150.00),
       ('màn hình lg 27inch', array ['electronics', 'monitors'], 600.00),
       ('tai nghe sony', array ['electronics', 'audio'], 800.00);

insert into orders (customer_id, product_id, order_date, quantity)
values (1, 1, '2026-06-01', 1),
       (1, 2, '2026-06-02', 2),
       (2, 3, '2026-06-01', 1),
       (3, 4, '2026-06-03', 2),
       (4, 5, '2026-06-02', 5),
       (5, 1, '2026-06-04', 1),
       (1, 3, '2026-06-05', 1),
       (2, 2, '2026-06-05', 3),
       (3, 1, '2026-06-06', 1),
       (4, 4, '2026-06-07', 1);

--2. Tối ưu truy vấn tìm kiếm khách hàng và sản phẩm:
--a. Tạo chỉ mục B-tree trên cột email để tối ưu tìm khách hàng theo email
create index idx_customers_email on customers using btree (email);

-- b. hash trên city (phù hợp với truy vấn dấu "=")
create index idx_customers_city_hash on customers using hash (city);

-- c. gin trên category (tối ưu cho tìm kiếm mảng array)
create index idx_products_category_gin on products using gin (category);

-- d. gist trên price
-- (cần bật extension btree_gist để gist có thể hoạt động với kiểu numeric)
create extension if not exists btree_gist;
create index idx_products_price_gist on products using gist (price);

--3. Thực hiện một số truy vấn trước và sau khi có Index:
--a. Tìm khách hàng có email cụ thể
explain analyze
select *
from customers
where email = 'a@gmail.com';

-- b. tìm sản phẩm có category chứa 'electronics'
explain analyze
select *
from products
where category @> array ['electronics'];

-- c. tìm sản phẩm trong khoảng giá từ 500 đến 1000
explain analyze
select *
from products
where price between 500 and 1000;

--4. Thực hiện Clustered Index trên bảng orders theo cột order_date
create index idx_orders_order_date on orders using btree (order_date);
cluster orders using idx_orders_order_date;

--5. Sử dụng View để:
--a. Xem top 3 khách hàng mua nhiều nhất
create view v_top_customer_buy as
select c.full_name,
       sum(o.quantity) as total_quantity
from customers c
         join orders o on c.customer_id = o.customer_id
group by c.full_name
order by total_quantity desc
limit 3;

select *
from v_top_customer_buy;

--b. Xem tổng doanh thu theo từng sản phẩm
create view v_total_revenue_product as
select p.product_name,
       sum(p.price * o.quantity) as "Tổng doanh thu"
from products p
         join orders o on p.product_id = o.product_id
group by p.product_name;

select *
from v_total_revenue_product;

--6. Thực hiện cập nhật dữ liệu qua View có thể ghi:
-- a. tạo view cho phép chỉnh sửa (với check option)
create view v_customer_city as
select customer_id, full_name, city
from customers
with check option;

select *
from v_customer_city;

-- b. thử cập nhật thành phố của khách hàng số 1 thông qua view
update v_customer_city
set city = 'nha trang'
where customer_id = 1;

select *
from customers
where customer_id = 1;