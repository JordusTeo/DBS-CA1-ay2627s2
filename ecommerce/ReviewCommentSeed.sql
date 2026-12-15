-- REVIEW -- 
-- member id, product id, rating, review text

SELECT create_review(2, 1, 5, 'Awesome'); -- Member 2, product 1 : Johnsmith, Hydromax classic 500ml
-- Johnsmith makes a review on product 1

-- SELECT * FROM get_reviews(2); -> Member 2: johnsmith

SELECT create_review(3, 2, 4, 'Keeps my drinks cold all day.'); -- Member 3, product 2 : janetaylor, Hydromax Insulated 750ml
-- janetaylor makes a review on product 2

-- SELECT * FROM get_reviews(3) -> Member 3: janetaylor

SELECT create_review(3, 7, 5, 'My kid loves it.'); -- Member 3, product 7 : janetaylor, Hydromax Kids 300ml
SELECT create_review(4, 3, 2, 'Too heavy');
SELECT create_review(5, 4, 3, 'Slim and fits my bag, but the lid is tight.');


-- COMMENT -- 
-- member id, review id, comment text, parent comment id


-- johnsmith's review (id 1): comments and a nested thread
SELECT create_comment(3, 1, 'Does it leak in a bag?');
SELECT create_comment(2, 1, 'No leaks at all.', 1);          -- author replies
SELECT create_comment(3, 1, 'Great, thanks!', 2);
SELECT create_comment(4, 1, 'Same experience here.');
-- janetaylor's review (id 2)
SELECT create_comment(2, 2, 'How heavy is it when full?');
SELECT create_comment(3, 2, 'About 1 kg with 750ml.', 5);