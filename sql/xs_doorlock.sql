-- XS-DoorLock makes these tables itself on first start. Run this only if your database user cannot create tables.

CREATE TABLE IF NOT EXISTS `xs_doorlock_buildings` (
    `id`           INT          NOT NULL AUTO_INCREMENT,
    `name`         VARCHAR(64)  NOT NULL,
    `lock_version` INT          NOT NULL DEFAULT 1,
    `created_at`   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `xs_doorlock_doors` (
    `id`          INT          NOT NULL AUTO_INCREMENT,
    `building_id` INT                   DEFAULT NULL,
    `name`        VARCHAR(64)  NOT NULL,
    `data`        LONGTEXT     NOT NULL,
    `locked`      TINYINT(1)   NOT NULL DEFAULT 1,
    `created_at`  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at`  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_building` (`building_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
