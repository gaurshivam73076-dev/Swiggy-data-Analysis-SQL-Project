-- data cleaning (if any column has null value or not)
select 
	sum(case when State is null then 1 else 0 end ) state,
	sum(case when City is null then 1 else 0 end ) City,
	sum(case when Order_Date is null then 1 else 0 end ) Order_Date,
	sum(case when Restaurant_name is null then 1 else 0 end ) Restaurant_name,
	sum(case when Location is null then 1 else 0 end ) Location,
	sum(case when Category is null then 1 else 0 end ) Category,
	sum(case when Dish_Name is null then 1 else 0 end ) Dish_Name ,
	sum(case when Price_INR is null then 1 else 0 end ) Price_INR ,
	sum(case when Rating is null then 1 else 0 end ) Rating ,
	sum(case when Rating_Count is null then 1 else 0 end ) Rating_Count 
from dbo.swiggy_data;

--blank or empty strings

select * from dbo.swiggy_data
where State = '' or City = '' or  Restaurant_Name = '' 
or Location = '' or Category = '' or Dish_Name = '' 

--DUPLICATE DETECTION 

SELECT *, COUNT(*) dupli
from dbo.swiggy_data
group by State, City, Order_Date, Restaurant_Name, Location, Category, Dish_Name, Price_INR, Rating, Rating_Count
having count(*) > 1

-- DUPLICATE DELETETION

with cte as(
SELECT *,
	   ROW_NUMBER() OVER (PARTition by State, City, Order_Date, Restaurant_Name, Location,
	   Category, Dish_Name, Price_INR, Rating, Rating_Count
	   order by ( select null)) as rn
from dbo.swiggy_data)
delete from cte 
where rn > 1


-- CREATING SCHEMA 
-- DATE TABLE
create  table date_table(
DateID int identity(1,1) primary key,
Full_Date Date,
Year int,
Month int,
Month_Name varchar(20),
Quarter int,
Day int,
Week int)

-- Location Table

create table location_table(
locationID int  identity(1,1) primary key,
State varchar (100),
City varchar(100),
Location varchar(200)
)

-- restraurent table

create table restro_table (
RestraurentID int identity(1,1) primary key,
Restraurent_Name varchar(200)
)

--CATEGORY TABLE 

create table category_table(
categoryID int identity(1,1) primary key,
Category varchar(100) )

-- DISH TABLE

create table dish_table (
DishID int identity(1,1) primary key ,
 Dish_Name varchar(200) 
 )

 --creating fact table 

 create table fact_swiggy_orders(
 OrderID int identity(1,1) primary key,

 Date_ID int ,
 Price_INR decimal(10,2),
 Rating decimal (4,2),
 Rating_count int,

 Location_ID int,
 Restaurent_ID int,
 Category_ID int,
 Dish_ID int, 

 foreign key (Date_ID) references date_table(DateID),
 foreign key (location_ID) references location_table(LocationID),
 foreign key (Restaurent_ID) references restro_table(RestraurentID),
 foreign key (Category_ID) references category_table(CategoryID),
 foreign key (Dish_ID) references dish_table(DishID)
 )

 --INSERT DATA IN TABLES

 INsert into
			date_table (Full_Date, Year, Month,Month_Name, Quarter, Day, Week)
 select distinct 
				Order_Date, 
				Year(Order_Date), 
				Month(Order_Date),
				datename(month, Order_Date), 
				Datepart(Quarter, Order_Date), 
				Day(Order_Date),
				Datepart(Week, Order_Date) 
from swiggy_data
where Order_Date is not null;

--INSERT DATA INTO LOCATION TABLE

insert into
		location_table(State, City, Location)
SELECT distinct 
				State,
				City,
				Location
from swiggy_data;

--INSERT DATA INTO RESTRO TABLE

insert into 
			restro_table(Restraurent_Name)
select distinct 
				restaurant_Name
from swiggy_data;


--INSERT DATA INTO CATEGORY TABLE

insert into 
			category_table(Category)
select distinct  
				category
from swiggy_data;

--INSERT DATA INTO DISH TABLE

insert into 
			dish_table(Dish_Name)
select distinct 
				dish_Name
from swiggy_data;

-- INSERT DATA INTO FAACT TABLE

INSERT into fact_swiggy_orders
( Date_ID,
 Price_INR,
 Rating,
 Rating_count,
 Location_ID,
 Restaurent_ID,
 Category_ID,
 Dish_ID
 )
 select 
 dt.DateID,
 s.Price_INR,
 s.Rating,
 s.Rating_Count,

 lt.locationID,
 rt.RestraurentID,
 ct.categoryID,
 dit.DishID
 from swiggy_data s

 join date_table dt
 on dt.Full_Date = s.Order_Date

 join location_table lt
 on lt.State = s.State
 and lt.City = s.City
 and lt.Location = s.Location

 join restro_table rt 
 on rt.Restraurent_Name = s.Restaurant_Name

 join category_table ct
 on ct.Category = s.Category

 join dish_table dit
 on dit.Dish_Name = s.Dish_Name;


-- joining all


select * 
from fact_swiggy_orders f

join date_table d
on d.DateID = f.Date_ID

join location_table l
on l.locationID = f.Location_ID

join restro_table r
on r.RestraurentID = f.Restaurent_ID

join category_table c
on c.categoryID = f.Category_ID

join dish_table ds
on ds.DishID = f.Dish_ID;

--KPI's
-- TOTAL ORDERS
select count(*) Total_Orders
from fact_swiggy_orders

-- TOTAL REVENUE

SELECT
format(sum(convert(float, Price_INR))/1000000, 'N2') + ' INR MILLION' Total_revenue
from fact_swiggy_orders

-- AVRAGE DISH  PRICE

SELECT 
format(AVG(CONVERT(Float, Price_INR)), 'N2') + ' INR' Avg_Price
FROM fact_swiggy_orders

-- Average Rating

select 
avg(Rating) Avg_Rating
from fact_swiggy_orders

-- GRANULAR REQUERMENTS
-- MONTHLY ORDER TRENDS

SELECT 
d.Year,
d.Month,
d.month_Name,
COUNT(*) total_orders
from fact_swiggy_orders f
join date_table d 
on d.DateID =  f.Date_ID
group by d.Year,
d.Month,
d.month_Name
order  by COUNT(*) desc

-- MONTHLY REVENUE TREND

SELECT 
d.Year,
d.Month,
d.month_Name,
format(sum(convert(float, f.Price_INR))/1000000, 'N2') + ' INR MILLION' Total_revenue
from fact_swiggy_orders f
join date_table d 
on d.DateID =  f.Date_ID
group by d.Year,
d.Month,
d.month_Name
order  by format(sum(convert(float, f.Price_INR))/1000000, 'N2') + ' INR MILLION'  desc;

-- QUARTERLY ORDER TREND

SELECT 
d.Year,
d.Quarter,
count(*) Total_Orders
FROM fact_swiggy_orders f
join date_table d
on d.DateID = f.Date_ID
group by d.Year,
d.Quarter
order by count(*) desc

--QUARTERLY REVENUE TREND

SELECT 
d.Year,
d.Quarter,
format(sum(convert(float, f.Price_INR))/1000000, 'N2') + ' INR MILLION' Total_Revenue
FROM fact_swiggy_orders f
join date_table d
on d.DateID = f.Date_ID
group by d.Year,
d.Quarter
order by count(*) desc

-- YEARLY ORDERS TREND
SELECT 
d.Year,
count(*) Total_orders
from fact_swiggy_orders f 
join date_table d
on d.DateID = f.Date_ID
group by d.Year

--YEARLY REVENUE TREND

SELECT 
d.Year,
format(sum(convert(float, f.Price_INR))/1000000, 'N2') + ' INR MILLION' Total_Revenue
from fact_swiggy_orders f 
join date_table d
on d.DateID = f.Date_ID
group by d.Year


--WEEKLY ORDER TREND

SELECT 
datename(WEEKDAY, d.Full_Date) Day_Name,
count(*) Total_Orders
from fact_swiggy_orders f
join date_table d
on f.Date_ID = d.DateID
group by datename(WEEKDAY, d.Full_Date), datepart(weekday,d.Full_Date)
order by datepart(weekday,d.Full_Date)


-- TOP 10 CITIES BY ORDER VOLUME
select top 10 
l.City,
count(*) Order_Volume
from fact_swiggy_orders f
join location_table l
on Location_ID = f.Location_ID
group by l.City
ORDER BY count(*) desc;

select TOP 10
City,
count(Dish_Name) Ordert_Volume
 from dbo.swiggy_data
 group by City
ORDER BY count(Dish_Name);

-- TOTAL REVENUE BY STATE

select 
State,
format(sum(convert(float, Price_INR))/1000000, 'N2') + ' INR MILLION' Total_Revenue_by_State
from dbo.swiggy_data
 group by State
ORDER BY sum(Price_INR) desc;

--TOTAL REVENUE BY RESTRAURANT

select top 10
r.Restraurent_Name,
sum(f.Price_INR) Total_Revenue
from fact_swiggy_orders f
join restro_table r
on r.RestraurentID = f.Restaurent_ID
group by r.Restraurent_Name
order by sum(f.Price_INR)

-- Top Categories by Orders

SELECT 
c.Category,
count(*) Total_Orders
from fact_swiggy_orders f
join category_table c
on c.categoryID= f.Category_ID
group by c.Category
order by count(*) desc;


-- TOP 5 ORDERED DISH

select top 10
d.Dish_Name,
count(*)
from fact_swiggy_orders f 
join dish_table d
on d.DishID = f.Dish_ID
group by d.Dish_Name
order by count(*) desc;

-- CUISSINE PERFORMENCE BY ORDERS & RATING

SELECT 
c.Category,
count(*) Total_Orders,
format(avg(convert(float, f.Rating )), 'N2') Avg_Rating
from fact_swiggy_orders f
join category_table c
on c.categoryID =  f.Category_ID
group by c.Category
order by count(*) desc;

-- TOTAL ORDETRS BY PRICE PERFORMENCE

select 
case 
	when convert(float, Price_INR) < 100 then 'Under 100' 
	when convert(float, Price_INR) between 100 and 199 then '100-199' 
	when convert(float, Price_INR) between 200 and 299 then '200-299' 
	when convert(float, Price_INR) between 300 and 499 then '300-499'
	else '500+'
end as Price_range,
	count(*) Total_Orders
from fact_swiggy_orders
group by case 
	when convert(float, Price_INR) < 100 then 'Under 100' 
	when convert(float, Price_INR) between 100 and 199 then '100-199' 
	when convert(float, Price_INR) between 200 and 299 then '200-299' 
	when convert(float, Price_INR) between 300 and 499 then '300-499'
	else '500+'
end
order by Price_range desc;

-- DISTRIBUTION OF RATING

select 
Rating,
count(*) rating_count
from fact_swiggy_orders
group by Rating
order by count(*) desc;  