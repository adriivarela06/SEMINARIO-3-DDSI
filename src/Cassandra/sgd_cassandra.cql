-- =====================================================================
-- Seminario 3 DDSI - Modelo orientado a columnas (Apache Cassandra)
-- Responsable: Sergio Pelayo Ruiz Montañés
-- Sistema: DocuGest. Mismos datos de ejemplo que MongoDB y Neo4j
-- (usr_01..usr_04, DOC-001..DOC-004).
-- Ejecutar con cqlsh, línea a línea o con:  SOURCE '/ruta/sgd_cassandra.cql';
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. DDL: keyspace (equivale a la base de datos / esquema)
-- ---------------------------------------------------------------------
DROP KEYSPACE IF EXISTS sgd_ddsi;

CREATE KEYSPACE sgd_ddsi
  WITH replication = {'class': 'SimpleStrategy', 'replication_factor': 1};

USE sgd_ddsi;

-- ---------------------------------------------------------------------
-- 2. DDL: tablas. En Cassandra se diseña una tabla por cada consulta.
-- ---------------------------------------------------------------------
-- Usuarios del sistema (clave de partición: id)
CREATE TABLE usuarios (
    id           text PRIMARY KEY,
    nombre       text,
    email        text,
    departamento text,
    roles        set<text>,
    cuota_mb     int,
    activo       boolean
);

-- Documentos (clave de partición: id)
CREATE TABLE documentos (
    id              text PRIMARY KEY,
    titulo          text,
    categoria       text,
    estado          text,
    propietario_id  text,
    etiquetas       set<text>,
    tamano_total_kb int
);

-- Historial de versiones: una partición por documento, versiones
-- ordenadas de la más reciente a la más antigua
CREATE TABLE versiones_por_documento (
    documento_id text,
    num_version  int,
    autor_id     text,
    fecha        timestamp,
    nota         text,
    tamano_kb    int,
    aprobada     boolean,
    PRIMARY KEY ((documento_id), num_version)
) WITH CLUSTERING ORDER BY (num_version DESC);

-- Registro de accesos (auditoría): una partición por documento,
-- accesos ordenados del más reciente al más antiguo
CREATE TABLE accesos_por_documento (
    documento_id text,
    fecha        timestamp,
    usuario_id   text,
    evento       text,
    detalles     map<text, text>,
    PRIMARY KEY ((documento_id), fecha, usuario_id)
) WITH CLUSTERING ORDER BY (fecha DESC, usuario_id ASC);

-- Índice secundario para poder consultar documentos por estado
CREATE INDEX documentos_estado_idx ON documentos (estado);

DESCRIBE TABLES;
DESCRIBE TABLE versiones_por_documento;

-- ---------------------------------------------------------------------
-- 3. DML: inserción (INSERT en Cassandra es un "upsert")
-- ---------------------------------------------------------------------
INSERT INTO usuarios (id, nombre, email, departamento, roles, cuota_mb, activo)
VALUES ('usr_01', 'Ana López', 'ana.lopez@sgd-ejemplo.es', 'Dirección', {'admin', 'editor'}, 5000, true);
INSERT INTO usuarios (id, nombre, email, departamento, roles, cuota_mb, activo)
VALUES ('usr_02', 'Carlos Ruiz', 'carlos.ruiz@sgd-ejemplo.es', 'Ingeniería', {'editor'}, 2000, true);
INSERT INTO usuarios (id, nombre, email, departamento, roles, cuota_mb, activo)
VALUES ('usr_03', 'Elena Gómez', 'elena.gomez@sgd-ejemplo.es', 'Legal', {'lector', 'revisor'}, 1000, true);
INSERT INTO usuarios (id, nombre, email, departamento, roles, cuota_mb, activo)
VALUES ('usr_04', 'Marcos Pérez', 'marcos.perez@sgd-ejemplo.es', 'Ingeniería', {'lector'}, 500, false);

INSERT INTO documentos (id, titulo, categoria, estado, propietario_id, etiquetas, tamano_total_kb)
VALUES ('DOC-001', 'Manual de Seguridad SGD', 'normativa', 'publicado', 'usr_01', {'seguridad', 'iso'}, 1450);
INSERT INTO documentos (id, titulo, categoria, estado, propietario_id, etiquetas, tamano_total_kb)
VALUES ('DOC-002', 'Contrato Proveedor Cloud', 'legal', 'en_revision', 'usr_03', {'contrato', 'cloud'}, 920);
INSERT INTO documentos (id, titulo, categoria, estado, propietario_id, etiquetas, tamano_total_kb)
VALUES ('DOC-003', 'Especificación API v2', 'tecnico', 'en_revision', 'usr_02', {'api', 'rest'}, 2100);
INSERT INTO documentos (id, titulo, categoria, estado, propietario_id, etiquetas, tamano_total_kb)
VALUES ('DOC-004', 'Notas Reunión Prueba', 'temporal', 'borrador', 'usr_02', {'temporal'}, 120);

INSERT INTO versiones_por_documento (documento_id, num_version, autor_id, fecha, nota, tamano_kb, aprobada)
VALUES ('DOC-001', 1, 'usr_01', '2026-10-12', 'Borrador inicial', 600, true);
INSERT INTO versiones_por_documento (documento_id, num_version, autor_id, fecha, nota, tamano_kb, aprobada)
VALUES ('DOC-001', 2, 'usr_02', '2026-11-03', 'Políticas de acceso', 850, true);
INSERT INTO versiones_por_documento (documento_id, num_version, autor_id, fecha, nota, tamano_kb, aprobada)
VALUES ('DOC-003', 1, 'usr_02', '2026-12-01', 'Endpoints CRUD', 900, true);
INSERT INTO versiones_por_documento (documento_id, num_version, autor_id, fecha, nota, tamano_kb, aprobada)
VALUES ('DOC-003', 2, 'usr_02', '2026-12-10', 'Auth JWT', 1200, false);

INSERT INTO accesos_por_documento (documento_id, fecha, usuario_id, evento, detalles)
VALUES ('DOC-001', '2026-11-03 09:30:00', 'usr_02', 'subida_version', {'num_version': '2', 'ip': '10.0.1.24'});
INSERT INTO accesos_por_documento (documento_id, fecha, usuario_id, evento, detalles)
VALUES ('DOC-001', '2026-11-05 10:15:00', 'usr_03', 'descarga', {'formato': 'PDF', 'dispositivo': 'web'});
INSERT INTO accesos_por_documento (documento_id, fecha, usuario_id, evento, detalles)
VALUES ('DOC-001', '2026-12-02 16:40:00', 'usr_04', 'lectura', {'dispositivo': 'movil'});
INSERT INTO accesos_por_documento (documento_id, fecha, usuario_id, evento, detalles)
VALUES ('DOC-002', '2026-11-16 12:00:00', 'usr_01', 'cambio_permiso', {'usuario_afectado': 'usr_04', 'permiso_nuevo': 'lectura'});

-- ---------------------------------------------------------------------
-- 4. DML: modificación (UPDATE exige la clave primaria completa)
-- ---------------------------------------------------------------------
-- Cambiar el estado de los documentos pendientes de revisión
UPDATE documentos SET estado = 'publicado' WHERE id = 'DOC-002';
UPDATE documentos SET estado = 'publicado' WHERE id = 'DOC-003';

-- Añadir una etiqueta a un conjunto (set) sin reescribir el resto
UPDATE documentos SET etiquetas = etiquetas + {'aes-256'} WHERE id = 'DOC-001';

-- Nueva versión de un documento y actualización de su tamaño total
INSERT INTO versiones_por_documento (documento_id, num_version, autor_id, fecha, nota, tamano_kb, aprobada)
VALUES ('DOC-001', 3, 'usr_01', '2026-12-18', 'Anexo AES-256', 350, true);
UPDATE documentos SET tamano_total_kb = 1800 WHERE id = 'DOC-001';

-- Desactivar a un usuario
UPDATE usuarios SET activo = false WHERE id = 'usr_02';

-- ---------------------------------------------------------------------
-- 5. DML: borrado
-- ---------------------------------------------------------------------
-- Borrar una fila completa (una partición)
DELETE FROM documentos WHERE id = 'DOC-004';
-- Borrar una sola fila de una partición (una versión concreta)
DELETE FROM versiones_por_documento WHERE documento_id = 'DOC-003' AND num_version = 2;
-- Quitar un valor de un conjunto se hace con UPDATE y el operador "-"
UPDATE documentos SET etiquetas = etiquetas - {'iso'} WHERE id = 'DOC-001';

-- ---------------------------------------------------------------------
-- 6. Consultas (SELECT)
-- ---------------------------------------------------------------------
-- Usuarios y documentos
SELECT * FROM usuarios WHERE id = 'usr_01';
SELECT id, nombre, departamento, activo FROM usuarios;
SELECT id, titulo, estado, etiquetas FROM documentos WHERE id = 'DOC-001';

-- Documentos por estado (usa el índice secundario)
SELECT id, titulo, categoria FROM documentos WHERE estado = 'publicado';

-- Historial de versiones de un documento (sale ya ordenado, la más reciente primero)
SELECT num_version, autor_id, fecha, nota, aprobada
FROM versiones_por_documento WHERE documento_id = 'DOC-001';

-- Última versión de un documento (la que se descarga)
SELECT num_version, nota, tamano_kb
FROM versiones_por_documento WHERE documento_id = 'DOC-001' LIMIT 1;

-- Accesos a un documento desde una fecha (rango sobre la clave de ordenación)
SELECT fecha, usuario_id, evento, detalles
FROM accesos_por_documento
WHERE documento_id = 'DOC-001' AND fecha >= '2026-11-01';

-- Número de accesos de un documento (base del ranking de lecturas)
SELECT COUNT(*) FROM accesos_por_documento WHERE documento_id = 'DOC-001';

-- Consulta que Cassandra rechaza: filtrar por una columna sin índice ni clave.
-- Debe dar un error que pide ALLOW FILTERING; se usa para ilustrar la limitación.
-- SELECT * FROM documentos WHERE titulo = 'Manual de Seguridad SGD';
