# ST0525 DBS CA1 - HydroMax shop

# Tech stack
- Express.js
- PostgreSQL
- JWT + bcrypt

# Basic setup

change directory (cd) into ecommerce folder.

### 1. Install dependencies

npm install

### 2. Create .env.dev file

DATABASE_URL=postgresql://postgres:423423@localhost/CA2?sslmode=disable
PORT=3000
JWT_SECRET_KEY=your_jwt_secret_key
JWT_ALGORITHM=HS256

### 3. Setup database

npm run migration:reset
npm run seed

```bash
npm run migration:reset
```

This reads SQL files

### 4. Run the app

npm run dev

Open http://localhost:3000

## Scripts

npm run dev - Start dev server
npm run seed - Seed database
npm run migration:reset - Reset database

## Repository

https://github.com/JordusTeo/DBS-CA1-ay2627s2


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



