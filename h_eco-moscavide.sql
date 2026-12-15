drop database if exists heco;

create database heco character set utf8mb4 collate utf8mb4_unicode_ci;

use heco;

create table distritos (
    id int auto_increment primary key,
    nome longtext not null
);

create table municipios (
    id int auto_increment primary key,
    distrito_id int not null,
    nome longtext not null,
    limite multipolygon not null srid 4326,
    criado_em timestamp not null default current_timestamp,
    atualizado_em timestamp not null default current_timestamp on update current_timestamp,
    foreign key (distrito_id) references distritos (id)
);

create table contentores (
    id int auto_increment primary key,
    municipio_id int not null,
    tipo longtext not null,
    estado_atual enum('vazio', 'médio', 'cheio') not null default 'vazio',
    latitude double not null,
    longitude double not null,
    verificado boolean not null default true,
    criado_em timestamp not null default current_timestamp,
    atualizado_em timestamp not null default current_timestamp on update current_timestamp,
    foreign key (municipio_id) references municipios (id)
);

create table utilizadores (
    id int auto_increment primary key,
    municipio_id int not null,
    nome longtext not null,
    email longtext not null,
    hash_palavra_passe longtext not null,
    tipo enum(
        'administrador',
        'gestor municipal',
        'operador',
        'cidadão'
    ) not null,
    ativo boolean not null default true,
    criado_em timestamp not null default current_timestamp,
    atualizado_em timestamp not null default current_timestamp on update current_timestamp,
    foreign key (municipio_id) references municipios (id)
);

create table historico_contentores (
    id int auto_increment primary key,
    contentor_id int not null,
    estado enum('vazio', 'médio', 'cheio') not null,
    criado_em timestamp not null default current_timestamp,
    foreign key (contentor_id) references contentores (id)
);

create table ocorrencias (
    id int auto_increment primary key,
    utilizador_id int not null,
    contentor_id int not null,
    estado_reportado enum('vazio', 'médio', 'cheio') not null,
    prioridade enum('média', 'alta') not null default 'média',
    descricao longtext null,
    chave_armazenamento longtext not null,
    estado_validacao enum('pendente', 'rejeitada', 'aprovada') not null default 'pendente',
    criado_em timestamp not null default current_timestamp,
    foreign key (utilizador_id) references utilizadores (id),
    foreign key (contentor_id) references contentores (id)
);

create table notificacoes (
    id int auto_increment primary key,
    contentor_id int not null,
    mensagem longtext not null,
    entregue_em timestamp null default null,
    criado_em timestamp not null default current_timestamp,
    foreign key (contentor_id) references contentores (id)
);

insert into
    distritos (id, nome)
values
    (1, 'Lisboa');

insert into
    municipios (id, distrito_id, nome, limite)
values
    (
        1,
        1,
        'Moscavide',
        st_geomfromtext(
            'MULTIPOLYGON(((
            -9.1053577855 38.775025,
            -9.099425 38.775025,
            -9.099425 38.7830226965,
            -9.1053577855 38.7830226965,
            -9.1053577855 38.775025
        )))',
            4326,
            'axis-order=long-lat'
        )
    );

insert into
    contentores (
        id,
        municipio_id,
        tipo,
        estado_atual,
        latitude,
        longitude,
        verificado
    )
values
    (
        1,
        1,
        'Indiferenciado',
        'vazio',
        38.778000,
        -9.102000,
        true
    ),
    (
        2,
        1,
        'Papel e Cartão',
        'vazio',
        38.780000,
        -9.103000,
        true
    ),
    (
        3,
        1,
        'Embalagens',
        'vazio',
        38.782000,
        -9.101000,
        true
    ),
    (
        4,
        1,
        'Indiferenciado',
        'cheio',
        38.776800,
        -9.103600,
        true
    ),
    (
        5,
        1,
        'Embalagens',
        'médio',
        38.777200,
        -9.101200,
        true
    ),
    (
        6,
        1,
        'Vidro',
        'cheio',
        38.778100,
        -9.102800,
        true
    ),
    (
        7,
        1,
        'Papel e Cartão',
        'cheio',
        38.778600,
        -9.100900,
        true
    ),
    (
        8,
        1,
        'Indiferenciado',
        'médio',
        38.779300,
        -9.103900,
        true
    ),
    (
        9,
        1,
        'Embalagens',
        'cheio',
        38.779800,
        -9.101900,
        true
    ),
    (
        10,
        1,
        'Vidro',
        'médio',
        38.780400,
        -9.103300,
        true
    ),
    (
        11,
        1,
        'Indiferenciado',
        'cheio',
        38.780700,
        -9.101000,
        true
    ),
    (
        12,
        1,
        'Papel e Cartão',
        'médio',
        38.781200,
        -9.102500,
        true
    ),
    (
        13,
        1,
        'Embalagens',
        'cheio',
        38.781600,
        -9.104000,
        true
    ),
    (
        14,
        1,
        'Indiferenciado',
        'médio',
        38.777600,
        -9.102200,
        true
    ),
    (
        15,
        1,
        'Vidro',
        'cheio',
        38.781900,
        -9.101300,
        true
    );

insert into
    utilizadores (
        id,
        municipio_id,
        nome,
        email,
        hash_palavra_passe,
        tipo
    )
values
    (
        1,
        1,
        'Humayra Farage',
        'humayra@heco.pt',
        'humayra',
        'operador'
    ),
    (
        2,
        1,
        'Margarida Sumbo',
        'margarida@heco.pt',
        'margarida',
        'gestor municipal'
    ),
    (
        3,
        1,
        'Tiago João',
        'tiago@heco.pt',
        'tiago',
        'administrador'
    ),
    (
        4,
        1,
        'Ana Silva',
        'ana@heco.pt',
        'ana',
        'cidadão'
    );

insert into
    historico_contentores (contentor_id, estado, criado_em)
values
    (1, 'vazio', '2026-11-08 08:15:00'),
    (2, 'vazio', '2026-11-08 09:30:00'),
    (3, 'vazio', '2026-11-09 10:45:00'),
    (4, 'cheio', '2026-11-10 08:20:00'),
    (5, 'médio', '2026-11-10 11:35:00'),
    (6, 'cheio', '2026-11-11 09:10:00'),
    (7, 'cheio', '2026-11-11 14:25:00'),
    (8, 'médio', '2026-11-12 08:40:00'),
    (9, 'cheio', '2026-11-12 12:15:00'),
    (10, 'médio', '2026-11-13 09:05:00'),
    (11, 'cheio', '2026-11-13 15:30:00'),
    (12, 'médio', '2026-11-14 08:50:00'),
    (13, 'cheio', '2026-11-14 11:20:00'),
    (14, 'médio', '2026-11-15 10:10:00'),
    (15, 'cheio', '2026-11-15 16:45:00');
