-- ============================================================
-- REVIEW & COMMENT FEATURE
-- Run AFTER CreateDbTable.sql and SeedData.sql.
-- Safe to re-run (drops only the new objects).
--
-- Error codes raised by the functions (SQLSTATE) -> HTTP status in controllers:
--   RV400 validation failed   RV403 not allowed
--   RV404 record not found    RV409 conflict / duplicate
-- ============================================================

DROP FUNCTION IF EXISTS public.create_review(integer, integer, integer, text);
DROP FUNCTION IF EXISTS public.update_review(integer, integer, integer, text);
DROP FUNCTION IF EXISTS public.delete_review(integer, integer);
DROP FUNCTION IF EXISTS public.get_reviews(integer);
DROP FUNCTION IF EXISTS public.create_comment(integer, integer, text, integer);
DROP FUNCTION IF EXISTS public.get_comments(integer, integer);
DROP FUNCTION IF EXISTS public.delete_comment(integer, integer);
DROP TABLE IF EXISTS public.comment CASCADE;
DROP TABLE IF EXISTS public.review CASCADE;

-- ------------------------------------------------------------
-- TABLES
-- ------------------------------------------------------------

-- One review per member per product (a member may order a product many
-- times, but still only reviews the product once).
CREATE TABLE public.review (
    id           SERIAL PRIMARY KEY,
    member_id    INTEGER NOT NULL,
    product_id   INTEGER NOT NULL,
    rating       SMALLINT NOT NULL,
    review_text  VARCHAR(1000) NOT NULL,
    created_at   TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT now(),
    updated_at   TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT now(),
    CONSTRAINT fk_review_member  FOREIGN KEY (member_id)  REFERENCES public.member(id),
    CONSTRAINT fk_review_product FOREIGN KEY (product_id) REFERENCES public.product(id),
    CONSTRAINT uq_review_member_product UNIQUE (member_id, product_id),
    CONSTRAINT ck_review_rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT ck_review_text   CHECK (length(btrim(review_text)) > 0)
);
CREATE INDEX idx_review_product ON public.review(product_id);

-- Comments form a tree under a review (self-referencing parent_comment_id).
-- parent_comment_id NULL  = top-level comment on the review
-- parent_comment_id set   = reply to another comment
CREATE TABLE public.comment (
    id                 SERIAL PRIMARY KEY,
    review_id          INTEGER NOT NULL,
    member_id          INTEGER NOT NULL,
    parent_comment_id  INTEGER,
    comment_text       VARCHAR(500) NOT NULL,
    created_at         TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT now(),
    CONSTRAINT fk_comment_review FOREIGN KEY (review_id)
        REFERENCES public.review(id) ON DELETE CASCADE,
    CONSTRAINT fk_comment_member FOREIGN KEY (member_id)
        REFERENCES public.member(id),
    -- (id, review_id) is unique so a reply can be forced to sit in the SAME review as its parent
    CONSTRAINT uq_comment_id_review UNIQUE (id, review_id),
    CONSTRAINT fk_comment_parent FOREIGN KEY (parent_comment_id, review_id)
        REFERENCES public.comment(id, review_id) ON DELETE CASCADE,
    CONSTRAINT ck_comment_text CHECK (length(btrim(comment_text)) > 0)
);
CREATE INDEX idx_comment_review ON public.comment(review_id);
CREATE INDEX idx_comment_parent ON public.comment(parent_comment_id);

-- ------------------------------------------------------------
-- REVIEW FUNCTIONS
-- ------------------------------------------------------------

-- Create a review. Returns the new review id.
CREATE OR REPLACE FUNCTION public.create_review(
    p_member_id   INTEGER,
    p_product_id  INTEGER,
    p_rating      INTEGER,
    p_review_text TEXT
) RETURNS INTEGER
LANGUAGE plpgsql AS $$
DECLARE
    v_id INTEGER;
BEGIN
    IF p_member_id IS NULL OR NOT EXISTS (SELECT 1 FROM public.member WHERE id = p_member_id) THEN
        RAISE EXCEPTION 'Member does not exist.' USING ERRCODE = 'RV404';
    END IF;
    IF p_product_id IS NULL THEN
        RAISE EXCEPTION 'Product Id is required.' USING ERRCODE = 'RV400';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.product WHERE id = p_product_id) THEN
        RAISE EXCEPTION 'Product % does not exist.', p_product_id USING ERRCODE = 'RV404';
    END IF;
    IF p_rating IS NULL OR p_rating NOT BETWEEN 1 AND 5 THEN
        RAISE EXCEPTION 'Rating must be a whole number between 1 and 5.' USING ERRCODE = 'RV400';
    END IF;
    IF p_review_text IS NULL OR btrim(p_review_text) = '' THEN
        RAISE EXCEPTION 'Review text cannot be empty.' USING ERRCODE = 'RV400';
    END IF;
    IF length(p_review_text) > 1000 THEN
        RAISE EXCEPTION 'Review text cannot be longer than 1000 characters.' USING ERRCODE = 'RV400';
    END IF;

    -- Must have ordered the product, and the order must be COMPLETED
    IF NOT EXISTS (
        SELECT 1
        FROM public.sale_order so
        JOIN public.sale_order_item soi ON soi.sale_order_id = so.id
        WHERE so.member_id = p_member_id
          AND soi.product_id = p_product_id
    ) THEN
        RAISE EXCEPTION 'You can only review products that you have ordered.' USING ERRCODE = 'RV403';
    END IF;
    IF NOT EXISTS (
        SELECT 1
        FROM public.sale_order so
        JOIN public.sale_order_item soi ON soi.sale_order_id = so.id
        WHERE so.member_id = p_member_id
          AND soi.product_id = p_product_id
          AND so.status = 'COMPLETED'
    ) THEN
        RAISE EXCEPTION 'You can only review a product after your order is COMPLETED.' USING ERRCODE = 'RV403';
    END IF;

    IF EXISTS (SELECT 1 FROM public.review WHERE member_id = p_member_id AND product_id = p_product_id) THEN
        RAISE EXCEPTION 'You have already reviewed this product. Update your existing review instead.'
            USING ERRCODE = 'RV409';
    END IF;

    INSERT INTO public.review (member_id, product_id, rating, review_text)
    VALUES (p_member_id, p_product_id, p_rating, btrim(p_review_text))
    RETURNING id INTO v_id;

    RETURN v_id;
END;
$$;

-- Update the member's own review. Returns the review id.
CREATE OR REPLACE FUNCTION public.update_review(
    p_member_id   INTEGER,
    p_review_id   INTEGER,
    p_rating      INTEGER,
    p_review_text TEXT
) RETURNS INTEGER
LANGUAGE plpgsql AS $$
DECLARE
    v_owner INTEGER;
BEGIN
    IF p_review_id IS NULL THEN
        RAISE EXCEPTION 'Review Id is required.' USING ERRCODE = 'RV400';
    END IF;

    SELECT member_id INTO v_owner FROM public.review WHERE id = p_review_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Review % does not exist.', p_review_id USING ERRCODE = 'RV404';
    END IF;
    IF v_owner IS DISTINCT FROM p_member_id THEN
        RAISE EXCEPTION 'You can only update your own reviews.' USING ERRCODE = 'RV403';
    END IF;

    IF p_rating IS NULL OR p_rating NOT BETWEEN 1 AND 5 THEN
        RAISE EXCEPTION 'Rating must be a whole number between 1 and 5.' USING ERRCODE = 'RV400';
    END IF;
    IF p_review_text IS NULL OR btrim(p_review_text) = '' THEN
        RAISE EXCEPTION 'Review text cannot be empty.' USING ERRCODE = 'RV400';
    END IF;
    IF length(p_review_text) > 1000 THEN
        RAISE EXCEPTION 'Review text cannot be longer than 1000 characters.' USING ERRCODE = 'RV400';
    END IF;

    UPDATE public.review
       SET rating = p_rating,
           review_text = btrim(p_review_text),
           updated_at = now()
     WHERE id = p_review_id;

    RETURN p_review_id;
END;
$$;

-- Delete the member's own review. Its comments (and replies) are removed by
-- ON DELETE CASCADE. Returns how many comments were removed with it.
CREATE OR REPLACE FUNCTION public.delete_review(
    p_member_id INTEGER,
    p_review_id INTEGER
) RETURNS INTEGER
LANGUAGE plpgsql AS $$
DECLARE
    v_owner    INTEGER;
    v_comments INTEGER;
BEGIN
    IF p_review_id IS NULL THEN
        RAISE EXCEPTION 'Review Id is required.' USING ERRCODE = 'RV400';
    END IF;

    SELECT member_id INTO v_owner FROM public.review WHERE id = p_review_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Review % does not exist.', p_review_id USING ERRCODE = 'RV404';
    END IF;
    IF v_owner IS DISTINCT FROM p_member_id THEN
        RAISE EXCEPTION 'You can only delete your own reviews.' USING ERRCODE = 'RV403';
    END IF;

    SELECT count(*) INTO v_comments FROM public.comment WHERE review_id = p_review_id;
    DELETE FROM public.review WHERE id = p_review_id;   -- cascades to comment

    RETURN v_comments;
END;
$$;

-- All reviews written by a member (newest review id first).
CREATE OR REPLACE FUNCTION public.get_reviews(p_member_id INTEGER)
RETURNS TABLE (
    review_id    INTEGER,
    product_id   INTEGER,
    product_name VARCHAR,
    rating       SMALLINT,
    review_text  VARCHAR,
    created_at   TIMESTAMP,
    updated_at   TIMESTAMP
)
LANGUAGE plpgsql AS $$
BEGIN
    IF p_member_id IS NULL OR NOT EXISTS (SELECT 1 FROM public.member WHERE id = p_member_id) THEN
        RAISE EXCEPTION 'Member does not exist.' USING ERRCODE = 'RV404';
    END IF;

    RETURN QUERY
    SELECT r.id, r.product_id, p.name, r.rating, r.review_text, r.created_at, r.updated_at
    FROM public.review r
    JOIN public.product p ON p.id = r.product_id
    WHERE r.member_id = p_member_id
    ORDER BY r.id DESC;
END;
$$;

-- ------------------------------------------------------------
-- COMMENT FUNCTIONS
-- ------------------------------------------------------------

-- Create a comment. p_parent_comment_id NULL = top-level comment, otherwise a reply.
--  * Top-level: any member EXCEPT the review author.
--  * Reply: parent must belong to the same review; the review author may reply
--    to other members' comments but not to their own.
CREATE OR REPLACE FUNCTION public.create_comment(
    p_member_id         INTEGER,
    p_review_id         INTEGER,
    p_comment_text      TEXT,
    p_parent_comment_id INTEGER DEFAULT NULL
) RETURNS INTEGER
LANGUAGE plpgsql AS $$
DECLARE
    v_review_author  INTEGER;
    v_parent_review  INTEGER;
    v_parent_member  INTEGER;
    v_id             INTEGER;
BEGIN
    IF p_member_id IS NULL OR NOT EXISTS (SELECT 1 FROM public.member WHERE id = p_member_id) THEN
        RAISE EXCEPTION 'Member does not exist.' USING ERRCODE = 'RV404';
    END IF;
    IF p_review_id IS NULL THEN
        RAISE EXCEPTION 'Review Id is required.' USING ERRCODE = 'RV400';
    END IF;
    IF p_comment_text IS NULL OR btrim(p_comment_text) = '' THEN
        RAISE EXCEPTION 'Comment text cannot be empty.' USING ERRCODE = 'RV400';
    END IF;
    IF length(p_comment_text) > 500 THEN
        RAISE EXCEPTION 'Comment cannot be longer than 500 characters.' USING ERRCODE = 'RV400';
    END IF;

    SELECT member_id INTO v_review_author FROM public.review WHERE id = p_review_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Review % does not exist.', p_review_id USING ERRCODE = 'RV404';
    END IF;

    IF p_parent_comment_id IS NULL THEN
        IF p_member_id = v_review_author THEN
            RAISE EXCEPTION 'You cannot comment on your own review. You may reply to other members'' comments instead.'
                USING ERRCODE = 'RV403';
        END IF;
    ELSE
        SELECT review_id, member_id INTO v_parent_review, v_parent_member
        FROM public.comment WHERE id = p_parent_comment_id;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'The comment you are replying to does not exist.' USING ERRCODE = 'RV404';
        END IF;
        IF v_parent_review <> p_review_id THEN
            RAISE EXCEPTION 'The comment you are replying to does not belong to this review.' USING ERRCODE = 'RV400';
        END IF;
        IF p_member_id = v_review_author AND v_parent_member = p_member_id THEN
            RAISE EXCEPTION 'As the review author, you can only reply to comments made by other members.'
                USING ERRCODE = 'RV403';
        END IF;
    END IF;

    INSERT INTO public.comment (review_id, member_id, parent_comment_id, comment_text)
    VALUES (p_review_id, p_member_id, p_parent_comment_id, btrim(p_comment_text))
    RETURNING id INTO v_id;

    RETURN v_id;
END;
$$;

-- Retrieve comments as a tree, flattened in display order (parent immediately
-- followed by its replies). Filter by review, by product, or both.
-- depth 0 = top-level comment.
CREATE OR REPLACE FUNCTION public.get_comments(
    p_review_id  INTEGER DEFAULT NULL,
    p_product_id INTEGER DEFAULT NULL
)
RETURNS TABLE (
    comment_id          INTEGER,
    review_id           INTEGER,
    parent_comment_id   INTEGER,
    member_id           INTEGER,
    member_username     VARCHAR,
    reply_to_username   VARCHAR,
    comment_text        VARCHAR,
    created_at          TIMESTAMP,
    depth               INTEGER
)
LANGUAGE plpgsql AS $$
BEGIN
    IF p_review_id IS NULL AND p_product_id IS NULL THEN
        RAISE EXCEPTION 'Provide a review id or a product id.' USING ERRCODE = 'RV400';
    END IF;
    IF p_review_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.review r WHERE r.id = p_review_id) THEN
        RAISE EXCEPTION 'Review % does not exist.', p_review_id USING ERRCODE = 'RV404';
    END IF;

    RETURN QUERY
    WITH RECURSIVE tree AS (
        SELECT c.id, c.review_id, c.parent_comment_id, c.member_id, c.comment_text, c.created_at,
               0 AS depth, ARRAY[c.id] AS path
        FROM public.comment c
        WHERE c.parent_comment_id IS NULL
        UNION ALL
        SELECT c.id, c.review_id, c.parent_comment_id, c.member_id, c.comment_text, c.created_at,
               t.depth + 1, t.path || c.id
        FROM public.comment c
        JOIN tree t ON c.parent_comment_id = t.id
    )
    SELECT t.id, t.review_id, t.parent_comment_id, t.member_id,
           m.username, pm.username, t.comment_text, t.created_at, t.depth
    FROM tree t
    JOIN public.review r ON r.id = t.review_id
    JOIN public.member m ON m.id = t.member_id
    LEFT JOIN public.comment pc ON pc.id = t.parent_comment_id
    LEFT JOIN public.member pm ON pm.id = pc.member_id
    WHERE (p_review_id  IS NULL OR t.review_id  = p_review_id)
      AND (p_product_id IS NULL OR r.product_id = p_product_id)
    ORDER BY t.review_id, t.path;   -- ids grow with time, so siblings stay chronological
END;
$$;

-- Delete one of the member's own comments. Replies beneath it are removed
-- too (ON DELETE CASCADE). Returns the number of comments removed.
CREATE OR REPLACE FUNCTION public.delete_comment(
    p_member_id  INTEGER,
    p_comment_id INTEGER
) RETURNS INTEGER
LANGUAGE plpgsql AS $$
DECLARE
    v_owner   INTEGER;
    v_removed INTEGER;
BEGIN
    IF p_comment_id IS NULL THEN
        RAISE EXCEPTION 'Comment Id is required.' USING ERRCODE = 'RV400';
    END IF;

    SELECT member_id INTO v_owner FROM public.comment WHERE id = p_comment_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Comment % does not exist.', p_comment_id USING ERRCODE = 'RV404';
    END IF;
    IF v_owner IS DISTINCT FROM p_member_id THEN
        RAISE EXCEPTION 'You can only delete your own comments.' USING ERRCODE = 'RV403';
    END IF;

    WITH RECURSIVE sub AS (
        SELECT id FROM public.comment WHERE id = p_comment_id
        UNION ALL
        SELECT c.id FROM public.comment c JOIN sub s ON c.parent_comment_id = s.id
    )
    SELECT count(*) INTO v_removed FROM sub;

    DELETE FROM public.comment WHERE id = p_comment_id;   -- replies cascade

    RETURN v_removed;
END;
$$;
