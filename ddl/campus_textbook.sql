-- ============================================================
-- 校园二手教材交易平台 · 数据库建表脚本
-- 作者：徐万福  学号：202631020142  班级：26软件工程201班
-- 环境：MySQL 8.4.11 / InnoDB / utf8mb4
-- ============================================================
DROP DATABASE IF EXISTS campus_textbook;
CREATE DATABASE campus_textbook DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE campus_textbook;

-- 1. 用户表
CREATE TABLE sys_user (
  user_id       BIGINT       NOT NULL AUTO_INCREMENT COMMENT '用户ID',
  user_name     VARCHAR(30)  NOT NULL                COMMENT '登录账号',
  password      VARCHAR(100) NOT NULL                COMMENT '密码（BCrypt密文）',
  real_name     VARCHAR(30)  NOT NULL                COMMENT '真实姓名',
  student_no    VARCHAR(20)  DEFAULT NULL            COMMENT '学号（校外用户可为空）',
  college       VARCHAR(50)  DEFAULT NULL            COMMENT '学院',
  phone         VARCHAR(11)  NOT NULL                COMMENT '手机号',
  credit_score  INT          NOT NULL DEFAULT 100    COMMENT '信用分0-100',
  status        CHAR(1)      NOT NULL DEFAULT '0'    COMMENT '状态：0正常 1停用',
  create_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '注册时间',
  remark        VARCHAR(200) DEFAULT NULL            COMMENT '备注',
  PRIMARY KEY (user_id),
  UNIQUE KEY uk_user_name (user_name),
  UNIQUE KEY uk_student_no (student_no),
  CONSTRAINT ck_user_credit CHECK (credit_score BETWEEN 0 AND 100),
  CONSTRAINT ck_user_status CHECK (status IN ('0','1'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户表';

-- 2. 角色表
CREATE TABLE sys_role (
  role_id    BIGINT      NOT NULL AUTO_INCREMENT COMMENT '角色ID',
  role_key   VARCHAR(50) NOT NULL                COMMENT '角色标识（代码用）',
  role_name  VARCHAR(30) NOT NULL                COMMENT '角色名称（界面用）',
  data_scope CHAR(1)     NOT NULL DEFAULT '1'    COMMENT '数据范围：1全部 2本学院 5仅本人',
  status     CHAR(1)     NOT NULL DEFAULT '0'    COMMENT '状态：0正常 1停用',
  remark     VARCHAR(200) DEFAULT NULL           COMMENT '备注',
  PRIMARY KEY (role_id),
  UNIQUE KEY uk_role_key (role_key),
  CONSTRAINT ck_role_scope CHECK (data_scope IN ('1','2','5'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色表';

-- 3. 权限表（菜单/按钮统一管理）
CREATE TABLE sys_permission (
  perm_id    BIGINT      NOT NULL AUTO_INCREMENT COMMENT '权限ID',
  perm_code  VARCHAR(50) NOT NULL                COMMENT '权限标识，如 book:audit',
  perm_name  VARCHAR(30) NOT NULL                COMMENT '权限名称',
  perm_type  CHAR(1)     NOT NULL                COMMENT '类型：M菜单 F按钮',
  parent_id  BIGINT      NOT NULL DEFAULT 0      COMMENT '父权限ID，0为顶级',
  remark     VARCHAR(200) DEFAULT NULL           COMMENT '备注',
  PRIMARY KEY (perm_id),
  UNIQUE KEY uk_perm_code (perm_code),
  CONSTRAINT ck_perm_type CHECK (perm_type IN ('M','F'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='权限表';

-- 4. 用户-角色关联表（m:n 消解）
CREATE TABLE sys_user_role (
  user_id BIGINT NOT NULL COMMENT '用户ID',
  role_id BIGINT NOT NULL COMMENT '角色ID',
  PRIMARY KEY (user_id, role_id),
  CONSTRAINT fk_ur_user FOREIGN KEY (user_id) REFERENCES sys_user (user_id),
  CONSTRAINT fk_ur_role FOREIGN KEY (role_id) REFERENCES sys_role (role_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户-角色关联表';

-- 5. 角色-权限关联表（m:n 消解）
CREATE TABLE sys_role_permission (
  role_id BIGINT NOT NULL COMMENT '角色ID',
  perm_id BIGINT NOT NULL COMMENT '权限ID',
  PRIMARY KEY (role_id, perm_id),
  CONSTRAINT fk_rp_role FOREIGN KEY (role_id) REFERENCES sys_role (role_id),
  CONSTRAINT fk_rp_perm FOREIGN KEY (perm_id) REFERENCES sys_permission (perm_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色-权限关联表';

-- 6. 教材分类表
CREATE TABLE biz_category (
  category_id   BIGINT      NOT NULL AUTO_INCREMENT COMMENT '分类ID',
  category_name VARCHAR(30) NOT NULL                COMMENT '分类名称',
  parent_id     BIGINT      NOT NULL DEFAULT 0      COMMENT '父分类ID，0为顶级',
  sort_no       INT         NOT NULL DEFAULT 0      COMMENT '排序号',
  PRIMARY KEY (category_id),
  UNIQUE KEY uk_category_name (category_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='教材分类表';

-- 7. 教材（商品）表
CREATE TABLE biz_book (
  book_id        BIGINT       NOT NULL AUTO_INCREMENT COMMENT '教材ID',
  seller_id      BIGINT       NOT NULL                COMMENT '卖家用户ID',
  category_id    BIGINT       NOT NULL                COMMENT '分类ID',
  title          VARCHAR(80)  NOT NULL                COMMENT '教材名称',
  isbn           VARCHAR(13)  DEFAULT NULL            COMMENT 'ISBN（10或13位）',
  course_name    VARCHAR(50)  DEFAULT NULL            COMMENT '对应课程',
  price          DECIMAL(8,2) NOT NULL                COMMENT '售价（元）',
  original_price DECIMAL(8,2) DEFAULT NULL            COMMENT '原价（元）',
  condition_level TINYINT     NOT NULL                COMMENT '成色1-5（5成新）',
  cover_url      VARCHAR(255) DEFAULT NULL            COMMENT '封面图片地址',
  status         TINYINT      NOT NULL DEFAULT 0      COMMENT '0待审核 1在售 2已售 3下架',
  publish_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '发布时间',
  PRIMARY KEY (book_id),
  KEY idx_book_seller (seller_id),
  KEY idx_book_category (category_id),
  CONSTRAINT fk_book_seller FOREIGN KEY (seller_id) REFERENCES sys_user (user_id),
  CONSTRAINT fk_book_category FOREIGN KEY (category_id) REFERENCES biz_category (category_id),
  CONSTRAINT ck_book_price CHECK (price > 0 AND price <= 9999.99),
  CONSTRAINT ck_book_cond CHECK (condition_level BETWEEN 1 AND 5),
  CONSTRAINT ck_book_status CHECK (status IN (0,1,2,3)),
  CONSTRAINT ck_book_isbn CHECK (isbn IS NULL OR CHAR_LENGTH(isbn) IN (10,13))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='教材表';

-- 8. 订单表（一个订单只对应一个卖家，便于线下面交）
CREATE TABLE biz_order (
  order_id     BIGINT       NOT NULL AUTO_INCREMENT COMMENT '订单ID',
  order_no     VARCHAR(32)  NOT NULL                COMMENT '订单号',
  buyer_id     BIGINT       NOT NULL                COMMENT '买家用户ID',
  seller_id    BIGINT       NOT NULL                COMMENT '卖家用户ID',
  total_amount DECIMAL(10,2) NOT NULL               COMMENT '订单总额（元）',
  order_status TINYINT      NOT NULL DEFAULT 0      COMMENT '0待付款 1已付款 2已完成 3已取消',
  trade_place  VARCHAR(50)  DEFAULT NULL            COMMENT '面交地点',
  create_time  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '下单时间',
  finish_time  DATETIME     DEFAULT NULL            COMMENT '完成时间',
  PRIMARY KEY (order_id),
  UNIQUE KEY uk_order_no (order_no),
  KEY idx_order_buyer (buyer_id),
  CONSTRAINT fk_order_buyer FOREIGN KEY (buyer_id) REFERENCES sys_user (user_id),
  CONSTRAINT fk_order_seller FOREIGN KEY (seller_id) REFERENCES sys_user (user_id),
  CONSTRAINT ck_order_status CHECK (order_status IN (0,1,2,3)),
  CONSTRAINT ck_order_amount CHECK (total_amount >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='订单表';

-- 9. 订单明细表（记录成交价快照）
CREATE TABLE biz_order_item (
  item_id    BIGINT       NOT NULL AUTO_INCREMENT COMMENT '明细ID',
  order_id   BIGINT       NOT NULL                COMMENT '订单ID',
  book_id    BIGINT       NOT NULL                COMMENT '教材ID',
  deal_price DECIMAL(8,2) NOT NULL                COMMENT '成交单价快照（元）',
  PRIMARY KEY (item_id),
  UNIQUE KEY uk_item_book (book_id),
  KEY idx_item_order (order_id),
  CONSTRAINT fk_item_order FOREIGN KEY (order_id) REFERENCES biz_order (order_id),
  CONSTRAINT fk_item_book FOREIGN KEY (book_id) REFERENCES biz_book (book_id),
  CONSTRAINT ck_item_price CHECK (deal_price > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='订单明细表';

-- 10. 评价表（一个订单最多一次评价）
CREATE TABLE biz_review (
  review_id   BIGINT      NOT NULL AUTO_INCREMENT COMMENT '评价ID',
  order_id    BIGINT      NOT NULL                COMMENT '订单ID',
  reviewer_id BIGINT      NOT NULL                COMMENT '评价人用户ID',
  score       TINYINT     NOT NULL                COMMENT '评分1-5',
  content     VARCHAR(300) DEFAULT NULL           COMMENT '评价内容',
  create_time DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '评价时间',
  PRIMARY KEY (review_id),
  UNIQUE KEY uk_review_order (order_id),
  KEY idx_review_user (reviewer_id),
  CONSTRAINT fk_review_order FOREIGN KEY (order_id) REFERENCES biz_order (order_id),
  CONSTRAINT fk_review_user FOREIGN KEY (reviewer_id) REFERENCES sys_user (user_id),
  CONSTRAINT ck_review_score CHECK (score BETWEEN 1 AND 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='评价表';