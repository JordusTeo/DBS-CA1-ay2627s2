# ST0525 DBS CA1 - HydroMax shop

# Basic setup

change directory (cd) into ecommerce folder.
run npm i to install the node_modules package.

Run CreateDBTable.sql then SeedData.sql for existing tables. Then run ReviewComment.sql and optionally run ReviewCommentSeed.sql for demo reviews.

START THE SERVER
npm start / npm run dev
Go to localhost:3000 for the ecommerce website

## ----------- REVIEW ------------

## Creating a review 
Endpoint: /review/create
- Key in product id, rating, and review text, then click create

## Retrieving all my reviews 
Endpoint: /review/retrieve/all
The page would show:
# the review id,
# product name, 
# review text,
# last updated

# UPDATE / DELETE

## Updating a review
Endpoint: /review/update
Under all my reviews, click update for which review you want to update
- Key in product id, rating, and review text, then click update

## Deleting a review
Endpoint: /review/delete
Under all my reviews, click delete for which review you want to delete
- Key in review id of review you want to delete


## ----------- COMMENTS ---------------

The comments for reviews can be found under the endpoint retrieve single product
/product/retrieve

The page would show multiple reviews for that product

For each review, its comments would be displayed under it

# Retrieve single product

-- Page format display --

TOP
Single product name, description, unit price, country, product type, image, manufactured on

BELOW
 -- Reviews for this product

Review 1
Comments

Review 2
Comments



