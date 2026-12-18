CREATE CONSTRAINT usuario_id_unico IF NOT EXISTS
FOR (u:Usuario)
REQUIRE u.id IS UNIQUE;

CREATE CONSTRAINT documento_id_unico IF NOT EXISTS
FOR (d:Documento)
REQUIRE d.id IS UNIQUE;

CREATE INDEX documento_categoria IF NOT EXISTS
FOR (d:Documento)
ON (d.categoria);

SHOW CONSTRAINTS;

CREATE
  (u1:Usuario
    {
      id: 'usr_01',
      nombre: 'Ana López',
      departamento: 'Dirección',
      activo: true
    }),
  (u2:Usuario
    {
      id: 'usr_02',
      nombre: 'Carlos Ruiz',
      departamento: 'Ingeniería',
      activo: true
    }),
  (u3:Usuario
    {id: 'usr_03', nombre: 'Elena Gómez', departamento: 'Legal', activo: true}),
  (u4:Usuario
    {
      id: 'usr_04',
      nombre: 'Marcos Díaz',
      departamento: 'Ingeniería',
      activo: false
    }),
  (d1:Documento
    {
      id: 'DOC-001',
      titulo: 'Manual de Seguridad SGD',
      categoria: 'normativa',
      estado: 'publicado',
      tamano_kb: 1800
    }),
  (d2:Documento
    {
      id: 'DOC-002',
      titulo: 'Contrato Proveedor Cloud',
      categoria: 'legal',
      estado: 'publicado',
      tamano_kb: 920
    }),
  (d3:Documento
    {
      id: 'DOC-003',
      titulo: 'Especificación API v2',
      categoria: 'tecnico',
      estado: 'borrador',
      tamano_kb: 2100
    }),
  (e1:Etiqueta {nombre: 'seguridad'}),
  (e2:Etiqueta {nombre: 'cloud'}),
  (e3:Etiqueta {nombre: 'api'}),
  (u1)-[:PROPIETARIO_DE]->(d1),
  (u3)-[:PROPIETARIO_DE]->(d2),
  (u2)-[:PROPIETARIO_DE]->(d3),
  (u1)-[:TIENE_PERMISO {nivel: 'escritura'}]->(d3),
  (u3)-[:TIENE_PERMISO {nivel: 'lectura'}]->(d3),
  (u2)-[:TIENE_PERMISO {nivel: 'lectura'}]->(d1),
  (u2)-[:COLABORA_CON]->(u1),
  (u3)-[:COLABORA_CON]->(u1),
  (d1)-[:ETIQUETADO_CON]->(e1),
  (d2)-[:ETIQUETADO_CON]->(e2),
  (d3)-[:ETIQUETADO_CON]->(e3),
  (d3)-[:REFERENCIA_A]->(d1);

MATCH (d:Documento {id: 'DOC-003'})
SET d.estado = 'publicado', d.tamano_kb = 2250
RETURN
  d.id AS ID,
  d.titulo AS Titulo,
  d.estado AS Estado,
  d.tamano_kb AS Tamano_KB;

MATCH
  (u:Usuario {id: 'usr_03'})-[p:TIENE_PERMISO]->(d:Documento {id: 'DOC-003'})
SET p.nivel = 'escritura'
RETURN u.nombre AS Usuario, d.titulo AS Documento, p.nivel AS Nuevo_Permiso;

MATCH (u:Usuario {id: 'usr_04'})
DETACH DELETE u;

MATCH (n)-[r]->(m)
RETURN n, r, m;

MATCH (u:Usuario)-[p:TIENE_PERMISO]->(d:Documento)
WHERE p.nivel = 'escritura'
RETURN u.nombre AS Usuario, d.titulo AS Documento, p.nivel AS Permiso;

MATCH
  (u:Usuario {id: 'usr_03'})-[:TIENE_PERMISO]->
  (d1:Documento)-[:REFERENCIA_A]->
  (d2:Documento)
RETURN
  u.nombre AS Usuario,
  d1.titulo AS Documento_Acceso,
  d2.titulo AS Documento_Referenciado;

MATCH (u:Usuario)-[:PROPIETARIO_DE|TIENE_PERMISO]->(d:Documento)
RETURN u.nombre AS Usuario, count(DISTINCT d) AS Total_Documentos
ORDER BY Total_Documentos DESC;
