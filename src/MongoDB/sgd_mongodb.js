db = db.getSiblingDB("sgd_ddsi");
db.dropDatabase();

// DDL
db.createCollection("usuarios");
db.createCollection("documentos");
db.createCollection("auditoria_accesos");

// DML: Inserción
db.usuarios.insertMany([
  { _id: "usr_01", nombre: "Ana López", email: "ana.lopez@sgd-ejemplo.es", departamento: "Dirección", roles: ["admin", "editor"], cuota_mb: 5000, activo: true, contacto: { despacho: "101", extension: 4101 } },
  { _id: "usr_02", nombre: "Carlos Ruiz", email: "carlos.ruiz@sgd-ejemplo.es", departamento: "Ingeniería", roles: ["editor"], cuota_mb: 2000, activo: true, contacto: { despacho: "204", extension: 4204 } },
  { _id: "usr_03", nombre: "Elena Gómez", email: "elena.gomez@sgd-ejemplo.es", departamento: "Legal", roles: ["lector", "revisor"], cuota_mb: 1000, activo: true, contacto: { despacho: "112", extension: 4112 } },
  { _id: "usr_04", nombre: "Marcos Pérez", email: "marcos.perez@sgd-ejemplo.es", departamento: "Ingeniería", roles: ["lector"], cuota_mb: 500, activo: false, contacto: { despacho: "208", extension: 4208 } }
]);

db.documentos.insertMany([
  {
    _id: "DOC-001",
    titulo: "Manual de Seguridad SGD",
    categoria: "normativa",
    estado: "publicado",
    propietario_id: "usr_01",
    etiquetas: ["seguridad", "iso"],
    tamano_total_kb: 1450,
    versiones: [
      { num: 1, autor_id: "usr_01", fecha: ISODate("2026-10-12"), nota: "Borrador inicial", tamano_kb: 600, aprobada: true },
      { num: 2, autor_id: "usr_02", fecha: ISODate("2026-11-03"), nota: "Políticas de acceso", tamano_kb: 850, aprobada: true }
    ],
    permisos: [
      { usuario_id: "usr_02", nivel: "escritura" },
      { usuario_id: "usr_03", nivel: "lectura" }
    ]
  },
  {
    _id: "DOC-002",
    titulo: "Contrato Proveedor Cloud",
    categoria: "legal",
    estado: "en_revision",
    propietario_id: "usr_03",
    etiquetas: ["contrato", "cloud"],
    tamano_total_kb: 920,
    versiones: [
      { num: 1, autor_id: "usr_03", fecha: ISODate("2026-11-15"), nota: "Cláusulas SLA", tamano_kb: 920, aprobada: false }
    ],
    permisos: [
      { usuario_id: "usr_01", nivel: "escritura" },
      { usuario_id: "usr_04", nivel: "lectura" }
    ]
  },
  {
    _id: "DOC-003",
    titulo: "Especificación API v2",
    categoria: "tecnico",
    estado: "en_revision",
    propietario_id: "usr_02",
    etiquetas: ["api", "rest"],
    tamano_total_kb: 2100,
    versiones: [
      { num: 1, autor_id: "usr_02", fecha: ISODate("2026-12-01"), nota: "Endpoints CRUD", tamano_kb: 900, aprobada: true },
      { num: 2, autor_id: "usr_02", fecha: ISODate("2026-12-10"), nota: "Auth JWT", tamano_kb: 1200, aprobada: false }
    ],
    permisos: [
      { usuario_id: "usr_01", nivel: "escritura" },
      { usuario_id: "usr_03", nivel: "lectura" }
    ]
  }
]);

db.documentos.insertOne({
  _id: "DOC-004",
  titulo: "Notas Reunión Prueba",
  categoria: "temporal",
  estado: "borrador",
  propietario_id: "usr_02",
  etiquetas: ["temporal"],
  tamano_total_kb: 120,
  versiones: [{ num: 1, autor_id: "usr_02", fecha: ISODate("2026-12-16"), nota: "Apuntes", tamano_kb: 120, aprobada: false }],
  permisos: [{ usuario_id: "usr_01", nivel: "lectura" }]
});

db.auditoria_accesos.insertMany([
  { evento: "subida_version", documento_id: "DOC-001", usuario_id: "usr_02", fecha: ISODate("2026-11-03"), detalles: { num_version: 2, ip: "10.0.1.24" } },
  { evento: "descarga", documento_id: "DOC-001", usuario_id: "usr_03", fecha: ISODate("2026-11-05"), detalles: { formato: "PDF", dispositivo: "web" } },
  { evento: "cambio_permiso", documento_id: "DOC-002", usuario_id: "usr_01", fecha: ISODate("2026-11-16"), detalles: { usuario_afectado: "usr_04", permiso_nuevo: "lectura" } }
]);

// DML: Modificaciones y borrado
print("\n--- updateOne ---");
printjson(db.documentos.updateOne(
  { _id: "DOC-001" },
  {
    $push: { versiones: { num: 3, autor_id: "usr_01", fecha: ISODate("2026-12-18"), nota: "Anexo AES-256", tamano_kb: 350, aprobada: true } },
    $inc: { tamano_total_kb: 350 },
    $set: { ultima_revision: ISODate("2026-12-18") }
  }
));

print("\n--- updateMany ---");
printjson(db.documentos.updateMany({ estado: "en_revision" }, { $set: { estado: "publicado" } }));

print("\n--- deleteOne ---");
printjson(db.documentos.deleteOne({ _id: "DOC-004" }));

// Consultas
print("\n--- Consulta 1: usuarios activos ---");
printjson(db.usuarios.find({ activo: true }).toArray());

print("\n--- Consulta 2: $in + $gt + proyección ---");
printjson(db.documentos.find(
  { categoria: { $in: ["normativa", "tecnico", "legal"] }, tamano_total_kb: { $gt: 1500 } },
  { titulo: 1, categoria: 1, tamano_total_kb: 1, estado: 1 }
).toArray());

print("\n--- Consulta 3: $elemMatch + array embebido ---");
printjson(db.documentos.find(
  { permisos: { $elemMatch: { usuario_id: "usr_03", nivel: "lectura" } }, "versiones.aprobada": false },
  { titulo: 1, "versiones.num": 1, "versiones.aprobada": 1, permisos: 1 }
).toArray());