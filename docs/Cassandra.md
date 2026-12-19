# Modelo orientado a columnas: Apache Cassandra

**Responsable:** Sergio Pelayo Ruiz Montañés
**Modelo de datos:** orientado a columnas (wide-column / familia de columnas)
**SGBD elegido:** Apache Cassandra (software libre)
**Interfaz:** `cqlsh`, la consola propia de Cassandra


---

## 1. Descarga e instalación

Apache Cassandra es un SGBD NoSQL de software libre, de la Apache Software Foundation, orientado a columnas y pensado para manejar grandes volúmenes de datos distribuidos sin un único punto de fallo. Para la práctica se ha usado la versión estable (GA) publicada en la web oficial del proyecto, Apache Cassandra 5.0.

La instalación se ha hecho con **Docker**, que evita instalar Java y Python a mano. Los pasos son:

1. Instalar Docker (Docker Desktop en Windows/Mac o el paquete `docker` en Linux).
2. Descargar la imagen oficial: `docker pull cassandra:latest`.
3. Arrancar el servidor: `docker run --name cass_cluster -d cassandra:latest`. Cassandra tarda uno o dos minutos en estar listo.
4. Comprobar el estado: `docker exec -it cass_cluster nodetool status`. La columna de estado debe indicar `UN` (*Up/Normal*).
5. Abrir la consola de CQL: `docker exec -it cass_cluster cqlsh`.

![Captura 1: nodetool status con el nodo en UN](../img/Cassandra/Cap1.png)
![Captura 2: cqlsh arrancado](../img/Cassandra/Cap2.png)

**Interfaz gráfica.** El grupo propuso DBeaver, pero el driver de Cassandra de DBeaver solo está en sus ediciones de pago (Lite, Enterprise, Ultimate y Team), no en la Community. Por eso se ha utilizado **cqlsh**, la interfaz propia de Cassandra, que cumple lo que pide el enunciado y es el equivalente a SQL\*Plus en Oracle.

*(Alternativa sin Docker: descargar el paquete binario `.tar.gz` de la web oficial, tener Java instalado y Python 3.8–3.13 para `cqlsh`, descomprimirlo y arrancar con `bin/cassandra` y `bin/cqlsh`.)*

---

## 2. Descripción del DDL y el DML utilizados

Cassandra se maneja con **CQL** (Cassandra Query Language), cuya sintaxis es muy parecida a SQL, pero con diferencias importantes: no hay `JOIN`, no hay claves foráneas y las consultas deben apoyarse en la clave primaria. Por eso las tablas se diseñan a partir de las consultas que se van a hacer, no a partir de las entidades.

**DDL (definición de estructuras)**

| Comando | Para qué sirve |
|---|---|
| `CREATE KEYSPACE` | Crea el espacio de trabajo (equivale a una base de datos) y define la replicación de los datos. |
| `USE` | Selecciona el keyspace sobre el que se trabaja. |
| `CREATE TABLE` | Crea una tabla. La clave primaria se compone de una **clave de partición** (decide en qué nodo se guarda la fila) y, opcionalmente, **columnas de ordenación** (*clustering*). |
| `CREATE INDEX` | Crea un índice secundario para consultar por una columna que no es clave. |
| `DESCRIBE` | Muestra la definición de keyspaces y tablas. |
| `DROP KEYSPACE` | Elimina un keyspace entero. |

**DML (manejo de datos)**

| Comando | Para qué sirve |
|---|---|
| `INSERT` | Inserta una fila. En Cassandra funciona como *upsert*: si la clave ya existe, la sobrescribe. |
| `UPDATE` | Modifica columnas. Exige indicar la clave primaria completa en el `WHERE`. |
| `DELETE` | Borra filas o valores de columnas. |
| `SELECT` | Consulta datos. Solo admite filtrar por clave de partición, columnas de ordenación o columnas con índice. |

Tipos propios que se han utilizado: `set<text>` (conjunto de valores sin repetir) y `map<text, text>` (pares clave-valor), que permiten guardar listas de etiquetas o detalles sin crear tablas adicionales.

---

## 3. Sentencias empleadas

Se ha creado el keyspace `sgd_ddsi` con **cuatro tablas** relacionadas con DocuGest, usando los mismos datos de ejemplo que en MongoDB y Neo4j (`usr_01`…`usr_04`, `DOC-001`…`DOC-004`):

- `usuarios`: empleados, con sus roles en un `set<text>`.
- `documentos`: título, categoría, estado y etiquetas (`set<text>`).
- `versiones_por_documento`: historial de versiones. La clave de partición es el documento y las versiones se ordenan de la más reciente a la más antigua, así la última versión se obtiene con `LIMIT 1`.
- `accesos_por_documento`: registro de accesos del Subsistema 5, ordenado por fecha descendente, con los detalles en un `map<text, text>`.

**Creación de estructuras**
```sql
CREATE KEYSPACE sgd_ddsi
  WITH replication = {'class': 'SimpleStrategy', 'replication_factor': 1};
USE sgd_ddsi;

CREATE TABLE versiones_por_documento (
    documento_id text, num_version int, autor_id text,
    fecha timestamp, nota text, tamano_kb int, aprobada boolean,
    PRIMARY KEY ((documento_id), num_version)
) WITH CLUSTERING ORDER BY (num_version DESC);
```
![Captura 3: creación del keyspace y las tablas](../img/Cassandra/Cap3.png)

Para comprobar la estructura creada se han usado `DESCRIBE TABLES;` y `DESCRIBE TABLE versiones_por_documento;`. Cassandra muestra la clave como `PRIMARY KEY (documento_id, num_version)` y ordena las columnas alfabéticamente, además de los parámetros de almacenamiento por defecto (compactación, compresión, etc.).

![Captura 4: DESCRIBE TABLES y DESCRIBE TABLE versiones_por_documento](../img/Cassandra/Cap4.png)

**Inserción**
```sql
INSERT INTO documentos (id, titulo, categoria, estado, propietario_id, etiquetas, tamano_total_kb)
VALUES ('DOC-001', 'Manual de Seguridad SGD', 'normativa', 'publicado', 'usr_01', {'seguridad', 'iso'}, 1450);
```
![Captura 5: inserciones de datos y SELECT que comprueba usuarios y documentos](../img/Cassandra/Cap5.png)

Las filas no salen en el orden en que se insertaron: Cassandra reparte los datos por el *hash* de la clave de partición, así que el orden de un `SELECT` sin filtrar por clave no es predecible.

**Modificación**
```sql
UPDATE documentos SET estado = 'publicado' WHERE id = 'DOC-002';
UPDATE documentos SET etiquetas = etiquetas + {'aes-256'} WHERE id = 'DOC-001';
```
![Captura 6: modificaciones y SELECT que lo comprueba](../img/Cassandra/Cap6.png)

**Borrado**
```sql
DELETE FROM documentos WHERE id = 'DOC-004';
DELETE FROM versiones_por_documento WHERE documento_id = 'DOC-003' AND num_version = 2;
```
![Captura 7: borrados y SELECT que lo comprueba](../img/Cassandra/Cap7.png)

**Consultas**
```sql
SELECT num_version, nota, tamano_kb
FROM versiones_por_documento WHERE documento_id = 'DOC-001' LIMIT 1;

SELECT fecha, usuario_id, evento, detalles
FROM accesos_por_documento
WHERE documento_id = 'DOC-001' AND fecha >= '2026-11-01';

SELECT id, titulo FROM documentos WHERE estado = 'publicado';
```
![Captura 8: consultas y resultados](../img/Cassandra/Cap8.png)

Cassandra rechaza `SELECT * FROM documentos WHERE titulo = '…'`, porque `titulo` no es clave ni tiene índice, y pide añadir `ALLOW FILTERING` (recorrer toda la tabla). Se ha usado como ejemplo de su limitación.

![Captura 9: error al filtrar por una columna sin índice](../img/Cassandra/Cap9.png)

El script completo está en `src/Cassandra/sgd_cassandra.cql`.

---

## 4. ¿Sería adecuado para implementar DocuGest?

**Como base de datos principal, no.** DocuGest es un sistema con **relaciones y reglas de integridad** entre empleados, documentos, versiones, comentarios y categorías, y Cassandra no ofrece claves foráneas ni `JOIN`. Además:

- **Unicidad y restricciones.** Garantizar un DNI o un correo único, o la regla de que solo se comente en documentos publicados, exigiría hacerlo en la aplicación; Cassandra solo tiene transacciones ligeras (`IF NOT EXISTS`) para casos concretos.
- **Flujo de revisión (Subsistema 3).** Los cambios de estado y las comprobaciones de rol necesitan consistencia transaccional (ACID), y Cassandra prioriza disponibilidad y escalabilidad con consistencia ajustable.
- **Búsqueda cruzada (Subsistema 4).** El buscador por categoría, texto y etiquetas necesitaría una tabla por cada combinación de consulta, o índices secundarios con rendimiento limitado.

**Como complemento, sí encaja en una parte concreta**: el **registro de lecturas y las estadísticas (Subsistema 5)**. Es un volumen de datos que solo crece, se escribe de forma continua, se consulta por documento y por fecha (justo lo que hace bien una partición con ordenación por fecha) y no se modifica. Esto responde a la idea de **persistencia políglota** del tema: mantener los datos del flujo en el modelo relacional (Oracle) y llevar los registros de acceso a un almacén de columnas.

**Conclusión:** para el tamaño y los requisitos de DocuGest se mantiene el modelo relacional; Cassandra solo se justificaría si el registro de accesos creciera hasta volúmenes muy grandes.
