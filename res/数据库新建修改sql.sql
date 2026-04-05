-- ============================================================================
-- lkwg_wiki 图鉴库 · 数据模型与使用说明（与前端 src/types/pet.ts、接口约定对齐）
-- ============================================================================
--
-- 【整体方案】
-- 1) 主实体 pet：列表/卡片所需标量列 + 种族值 + 多图 URL；扩展展示（栖息地、线性进化链
--    等）优先放 detail_json，减少频繁改表。
-- 2) 特性/技能：规范化字典表 wiki_trait / wiki_skill + 关联表，便于多宠复用与后台维护。
-- 3) 多属性：pet_element 一对多；列表「主属性」仍可用 pet.element_type 冗余加速筛选。
-- 4) 进化：pet_evolution 表达「从 A 可到 B」的分支；一条 from 多条即多分支。
-- 5) 克制：element_matchup 全局表，按 (atk, def) 查倍率；详情里 type_matchups 由服务聚合。
-- 6) 软删：库内使用 del_flag（0 正常 / 1 已删）。接口 JSON 建议映射为前端已有字段 weight：
--    0 正常、-1 已删（与 pet.ts 注释一致），避免与 body_weight（展示文案）混淆。
-- 7) 接口（恢复后端时）：GET /client/1/pet/list | /detail-by-slug；管理端 /admin/1/pet/* 同路径。
--
-- 【执行方式】在新库或已清空相关表后整文件执行；已有旧表请先跑 res/清理pet图鉴相关表.sql
-- ============================================================================

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------------
-- 宠物主表 pet
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS pet (
    id BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键',
    slug VARCHAR(64) NOT NULL COMMENT 'URL 唯一标识',
    name VARCHAR(128) NOT NULL COMMENT '名称',
    display_code VARCHAR(32) NULL COMMENT '图鉴编号，如 N0002',
    element_type VARCHAR(32) NULL COMMENT '主属性，列表筛选/角标',
    rarity INT NOT NULL DEFAULT 0 COMMENT '稀有度 0~4+',
    description TEXT NULL COMMENT '简介',
    image_url VARCHAR(512) NULL COMMENT '默认立绘',
    image_url_shiny VARCHAR(512) NULL COMMENT '异色',
    image_url_fruit VARCHAR(512) NULL COMMENT '果实形态',
    image_url_egg VARCHAR(512) NULL COMMENT '精灵蛋',
    hp INT NOT NULL DEFAULT 0 COMMENT '种族值-生命',
    physical_attack INT NOT NULL DEFAULT 0 COMMENT '物攻',
    magic_attack INT NOT NULL DEFAULT 0 COMMENT '魔攻',
    physical_defense INT NOT NULL DEFAULT 0 COMMENT '物防',
    magic_defense INT NOT NULL DEFAULT 0 COMMENT '魔防',
    speed INT NOT NULL DEFAULT 0 COMMENT '速度',
    body_weight VARCHAR(64) NULL COMMENT '体重展示文案，如 3.62~4.6kg',
    size_text VARCHAR(64) NULL COMMENT '身高/体型展示文案',
    sort_order INT NOT NULL DEFAULT 0 COMMENT '排序，越小越靠前',
    status INT NOT NULL DEFAULT 1 COMMENT '1 上架 0 下架（与软删独立）',
    del_flag TINYINT NOT NULL DEFAULT 0 COMMENT '软删：0 正常 1 已删',
    create_time BIGINT NOT NULL DEFAULT 0 COMMENT '创建 Unix 秒',
    update_time BIGINT NOT NULL DEFAULT 0 COMMENT '更新 Unix 秒',
    detail_json LONGTEXT NULL COMMENT 'JSON 文本：habitats、evolution_chain、abilities、asset_tabs 覆盖等（MySQL 8+ 可改 JSON 类型）',
    PRIMARY KEY (id),
    UNIQUE KEY uk_pet_slug (slug),
    KEY idx_pet_list (status, del_flag, sort_order, id),
    KEY idx_pet_element_type (element_type),
    KEY idx_pet_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='宠物图鉴主表';

-- ---------------------------------------------------------------------------
-- 特性字典 + 宠物-特性关联
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS wiki_trait (
    id BIGINT NOT NULL AUTO_INCREMENT,
    slug VARCHAR(64) NOT NULL,
    name VARCHAR(128) NOT NULL,
    description TEXT NULL,
    icon_url VARCHAR(512) NULL,
    sort_order INT NOT NULL DEFAULT 0,
    status INT NOT NULL DEFAULT 1 COMMENT '1 启用 0 停用',
    del_flag TINYINT NOT NULL DEFAULT 0,
    create_time BIGINT NOT NULL DEFAULT 0,
    update_time BIGINT NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_wiki_trait_slug (slug),
    KEY idx_wiki_trait_status (status, del_flag)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='特性定义';

CREATE TABLE IF NOT EXISTS pet_trait_rel (
    pet_id BIGINT NOT NULL,
    trait_id BIGINT NOT NULL,
    sort_order INT NOT NULL DEFAULT 0,
    PRIMARY KEY (pet_id, trait_id),
    KEY idx_ptr_trait (trait_id),
    CONSTRAINT fk_ptr_pet FOREIGN KEY (pet_id) REFERENCES pet (id) ON DELETE CASCADE,
    CONSTRAINT fk_ptr_trait FOREIGN KEY (trait_id) REFERENCES wiki_trait (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='宠物拥有特性';

-- ---------------------------------------------------------------------------
-- 技能字典 + 宠物-技能关联
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS wiki_skill (
    id BIGINT NOT NULL AUTO_INCREMENT,
    slug VARCHAR(64) NOT NULL,
    name VARCHAR(128) NOT NULL,
    description TEXT NULL,
    element_type VARCHAR(32) NULL,
    power INT NOT NULL DEFAULT 0,
    skill_category VARCHAR(32) NULL COMMENT 'physical / magic / status 等',
    pp INT NOT NULL DEFAULT 0,
    icon_url VARCHAR(512) NULL,
    sort_order INT NOT NULL DEFAULT 0,
    status INT NOT NULL DEFAULT 1,
    del_flag TINYINT NOT NULL DEFAULT 0,
    create_time BIGINT NOT NULL DEFAULT 0,
    update_time BIGINT NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_wiki_skill_slug (slug),
    KEY idx_wiki_skill_status (status, del_flag)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='技能定义';

CREATE TABLE IF NOT EXISTS pet_skill_rel (
    pet_id BIGINT NOT NULL,
    skill_id BIGINT NOT NULL,
    learn_level INT NULL,
    learn_method VARCHAR(32) NULL COMMENT 'level / tm / egg / tutor',
    sort_order INT NOT NULL DEFAULT 0,
    PRIMARY KEY (pet_id, skill_id),
    KEY idx_psr_skill (skill_id),
    CONSTRAINT fk_psr_pet FOREIGN KEY (pet_id) REFERENCES pet (id) ON DELETE CASCADE,
    CONSTRAINT fk_psr_skill FOREIGN KEY (skill_id) REFERENCES wiki_skill (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='宠物可学技能';

-- ---------------------------------------------------------------------------
-- 进化分支（同一 from_pet_id 多条 = 多分支）
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS pet_evolution (
    id BIGINT NOT NULL AUTO_INCREMENT,
    from_pet_id BIGINT NOT NULL,
    to_pet_id BIGINT NOT NULL,
    condition_text TEXT NULL COMMENT '展示用条件说明',
    condition_type VARCHAR(32) NULL COMMENT 'level / item / time 等',
    condition_value VARCHAR(256) NULL COMMENT '结构化条件值',
    sort_order INT NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_pe_from_to (from_pet_id, to_pet_id),
    KEY idx_pe_from (from_pet_id),
    KEY idx_pe_to (to_pet_id),
    CONSTRAINT fk_pe_from FOREIGN KEY (from_pet_id) REFERENCES pet (id) ON DELETE CASCADE,
    CONSTRAINT fk_pe_to FOREIGN KEY (to_pet_id) REFERENCES pet (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='进化分支';

-- ---------------------------------------------------------------------------
-- 宠物多属性 + 全局属性克制
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS pet_element (
    pet_id BIGINT NOT NULL,
    element VARCHAR(32) NOT NULL COMMENT '属性代码，与 element_matchup 一致',
    sort_order INT NOT NULL DEFAULT 0,
    PRIMARY KEY (pet_id, element),
    CONSTRAINT fk_pel_pet FOREIGN KEY (pet_id) REFERENCES pet (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='宠物属性（多值）';

CREATE TABLE IF NOT EXISTS element_matchup (
    atk_element VARCHAR(32) NOT NULL,
    def_element VARCHAR(32) NOT NULL,
    multiplier DECIMAL(5, 2) NOT NULL COMMENT '伤害倍率',
    PRIMARY KEY (atk_element, def_element)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='属性克制倍率';

-- ============================================================================
-- 可选：属性主数据（带图标，供 types / type_matchups 展示）；v1 可不建，用代码写死映射
-- ============================================================================
/*
CREATE TABLE IF NOT EXISTS wiki_element (
    code VARCHAR(32) NOT NULL COMMENT '与 pet.element_type / pet_element.element 一致',
    name VARCHAR(64) NOT NULL,
    icon_url VARCHAR(512) NULL,
    sort_order INT NOT NULL DEFAULT 0,
    PRIMARY KEY (code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='属性元数据';
*/
