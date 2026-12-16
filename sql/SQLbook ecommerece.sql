--Top 10 sách bán chạy nhất
SELECT TOP 10
    product_id,
    title,
    quantity
FROM tada_data
ORDER BY quantity DESC;

--Top 10 sách có doanh thu cao nhất 
SELECT TOP 10
    product_id,
    title,
    revenue
FROM tada_data
ORDER BY revenue DESC;

--các sách có điểm đánh giá trung bình cao nhất (từ 4.8 trở lên) và có trên 100 lượt đánh giá
SELECT
    product_id,
    title,
    avg_rating,
    n_review
FROM tada_data
WHERE avg_rating >= 4.8
  AND n_review > 100
ORDER BY avg_rating DESC;

--tổng số lượng sách đã bán và tổng doanh thu theo từng thể loại 
SELECT
    category,
    SUM(quantity) AS total_quantity,
    SUM(revenue) AS total_revenue
FROM tada_data
GROUP BY category
ORDER BY total_revenue DESC;
--hiệu suất kinh doanh theo từng nhà xuất bản 
SELECT
    manufacturer,
    SUM(revenue) AS total_revenue,
    SUM(quantity) AS total_quantity,
    COUNT(product_id) AS total_books
FROM tada_data
GROUP BY manufacturer
ORDER BY total_revenue DESC,

--Phân tích hiệu suất theo phân khúc giá

SELECT
    price_segment,
    COUNT(product_id) AS total_books,
    SUM(quantity) AS total_quantity,
    SUM(revenue) AS total_revenue,
    AVG(current_price) AS avg_price
FROM tada_data
GROUP BY price_segment

--Những cuốn sách có mức giảm giá cao có bán được nhiều hơn không?
SELECT
    CASE
        WHEN discount_percent = 0 THEN N'Không giảm giá'
        WHEN discount_percent < 20 THEN N'Giảm dưới 20%'
        WHEN discount_percent < 40 THEN N'Giảm từ 20% đến dưới 40%'
        ELSE N'Giảm từ 40% trở lên'
    END AS discount_group,

    COUNT(product_id) AS total_books,
    AVG(discount_percent) AS avg_discount_percent,
    SUM(quantity) AS total_quantity,
    SUM(revenue) AS total_revenue

FROM tada_data
GROUP BY
    CASE
        WHEN discount_percent = 0 THEN N'Không giảm giá'
        WHEN discount_percent < 20 THEN N'Giảm dưới 20%'
        WHEN discount_percent < 40 THEN N'Giảm từ 20% đến dưới 40%'
        ELSE N'Giảm từ 40% trở lên'
    END
ORDER BY total_quantity DESC;

--Những cuốn sách nhiều lượt đánh giá có bán chạy hơn không?
SELECT
    CASE
        WHEN n_review = 0 THEN N'Chưa có đánh giá'
        WHEN n_review < 100 THEN N'Dưới 100 lượt'
        WHEN n_review < 500 THEN N'Từ 100 đến dưới 500 lượt'
        WHEN n_review < 1000 THEN N'Từ 500 đến dưới 1000 lượt'
        ELSE N'Từ 1000 lượt trở lên'
    END AS review_group,

    COUNT(product_id) AS total_books,
    AVG(CAST(quantity AS FLOAT)) AS avg_quantity,
    AVG(revenue) AS avg_revenue,
    SUM(quantity) AS total_quantity

FROM tada_data
GROUP BY
    CASE
        WHEN n_review = 0 THEN N'Chưa có đánh giá'
        WHEN n_review < 100 THEN N'Dưới 100 lượt'
        WHEN n_review < 500 THEN N'Từ 100 đến dưới 500 lượt'
        WHEN n_review < 1000 THEN N'Từ 500 đến dưới 1000 lượt'
        ELSE N'Từ 1000 lượt trở lên'
    END
ORDER BY avg_quantity DESC;

---Những cuốn sách được đánh giá cao nhưng chưa bán được nhiều
WITH MedianQuantity AS (
    SELECT DISTINCT
        PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY quantity)
        OVER () AS median_quantity
    FROM tada_data
)

SELECT
    b.product_id,
    b.title,
    b.avg_rating,
    b.n_review,
    b.quantity,
    b.revenue
FROM tada_data AS b
CROSS JOIN MedianQuantity AS m
WHERE b.avg_rating >= 4.5
  AND b.n_review > 0
  AND b.quantity <= m.median_quantity
ORDER BY b.avg_rating DESC, b.quantity ASC;

--Mỗi thể loại đóng góp bao nhiêu phần trăm vào tổng doanh thu
WITH CategoryRevenue AS (
    SELECT
        category,
        SUM(revenue) AS total_revenue
    FROM tada_data
    GROUP BY category
)

SELECT
    category,
    total_revenue,

    CAST(
        total_revenue * 100.0
        / SUM(total_revenue) OVER ()
        AS DECIMAL(10, 2)
    ) AS revenue_percentage

FROM CategoryRevenue
ORDER BY revenue_percentage DESC;
--sản phẩm đóng góp phần lớn doanh thu không

WITH ProductRevenue AS (
    SELECT
        product_id,
        title,
        revenue
    FROM tada_data
),
RankedProducts AS (
    SELECT
        product_id,
        title,
        revenue,

 
        ROW_NUMBER() OVER (
            ORDER BY revenue DESC
        ) AS revenue_rank,
        SUM(revenue) OVER (
            ORDER BY revenue DESC, product_id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_revenue,
        SUM(revenue) OVER () AS total_revenue

    FROM ProductRevenue
)

SELECT
    product_id,
    title,
    revenue,
    revenue_rank,
    cumulative_revenue,
    CAST(
        cumulative_revenue * 100.0 / NULLIF(total_revenue, 0)
        AS DECIMAL(10,2)
    ) AS cumulative_revenue_percentage

FROM RankedProducts
ORDER BY revenue_rank;
