# 🏥 Clínica Cure SA: base de datos hospitalaria

Trabajo práctico integrador de la materia **Bases de Datos Aplicadas** (Grupo 14, noviembre de 2023).

El proyecto modela e implementa en **SQL Server (T-SQL)** la base de datos `CureSA` de una clínica con varias sedes. Gestiona pacientes, médicos, especialidades, sedes, turnos, coberturas médicas (obras sociales y prepagas) y estudios clínicos. Incluye procesos de **importación masiva** desde archivos CSV y JSON, reglas de negocio con **stored procedures** y una **función que exporta XML** para informar a las obras sociales.

---

## 📑 Contenido

- [Estructura del repositorio](#-estructura-del-repositorio)
- [Modelo de datos](#-modelo-de-datos)
- [Conceptos desarrollados](#-conceptos-desarrollados)
- [Objetos programables](#-objetos-programables)
- [Cómo ejecutarlo](#-cómo-ejecutarlo)
- [Pruebas](#-pruebas)
- [Integrantes](#-integrantes)

---

## 📁 Estructura del repositorio

```
Base-de-datos-hospital/
├── Caratula.sql                  # Carátula del TP (materia, grupo, integrantes, fecha)
├── Script_creacion_objetos.sql   # DDL: base, esquemas, tablas, restricciones, SPs y función
├── Script_testing.sql            # Lote de pruebas de importación y de reglas de negocio
├── TP INTEGRADOR.ssmssln         # Solución de SQL Server Management Studio
└── Importar/                     # Archivos maestros que se importan
    ├── Medicos.csv                               # 63 médicos (17 especialidades)
    ├── Pacientes.csv                             # 999 pacientes
    ├── Prestador.csv                             # 21 planes de 6 prestadores
    ├── Sedes.csv                                 # 17 sedes de atención
    ├── Centro_Autorizaciones.Estudios clinicos.json  # 41 estudios con cobertura por plan
    ├── Clinica  Cure SA.png                      # DER del diseño inicial
    ├── Datos Hospital.xlsx                       # Planilla de datos de origen
    └── convertcsv.xlsx                           # Conversión auxiliar de datos
```

---

## 🗺️ Modelo de datos

### Diagrama entidad-relación

Diagrama del modelo implementado en `Script_creacion_objetos.sql`, con tipos de datos, claves y restricciones.

**Referencias:** `PK` clave primaria · `FK` clave foránea · `UK` valor único. Todas las claves foráneas aceptan `NULL`, salvo las que forman parte de una clave primaria compuesta.

```mermaid
erDiagram
    Especialidad["Medicos.Especialidad"] {
        int ID PK "IDENTITY(1,1)"
        varchar(30) Nombre UK
    }
    Medico["Medicos.Medico"] {
        int ID PK "IDENTITY(1,1)"
        varchar(20) Nombre
        varchar(20) Apellido
        int Nro_matricula UK
        int ID_especialidad FK "→ Especialidad.ID"
    }
    Sede["Hospital.Sede"] {
        int ID PK "IDENTITY(1,1)"
        varchar(20) Nombre
        varchar(max) Direccion "direccion, localidad (provincia)"
    }
    Dias_por_sede["Gestion.Dias_por_sede"] {
        int ID_sede PK, FK "→ Sede.ID"
        int ID_medico PK, FK "→ Medico.ID"
        varchar(15) Dia
        time Hora_inicio "turnos de 15 min"
    }
    Estado_turno["Gestion.Estado_turno"] {
        int ID PK "IDENTITY(1,1)"
        varchar(10) Nombre "DEFAULT Disponible · CHECK Disponible/Pendiente/Atendido/Ausente/Cancelado"
    }
    Tipo_turno["Gestion.Tipo_turno"] {
        int ID PK "IDENTITY(1,1)"
        varchar(10) Nombre "CHECK Presencial/Virtual"
    }
    Turno["Gestion.Turno"] {
        int ID PK "IDENTITY(1,1)"
        date Fecha
        time Hora
        int ID_medico FK "FK compuesta → Dias_por_sede"
        int ID_sede FK "FK compuesta → Dias_por_sede"
        int ID_estado_turno FK "→ Estado_turno.ID"
        int ID_tipo_turno FK "→ Tipo_turno.ID"
    }
    Reserva["Gestion.Reserva"] {
        int ID_paciente PK, FK "→ Paciente.ID"
        int ID_turno PK, FK "→ Turno.ID"
    }
    Usuario["Pacientes.Usuario"] {
        int ID PK "IDENTITY(1,1)"
        varchar(30) Contrasena "columna Contraseña"
        date Fecha_creacion "DEFAULT GETDATE()"
    }
    Domicilio["Pacientes.Domicilio"] {
        int ID PK "IDENTITY(1,1)"
        varchar(80) Calle
        int Numero "CHECK > 0"
        varchar(20) Piso
        varchar(10) Departamento
        int Cod_postal
        varchar(30) Pais
        varchar(40) Provincia
        varchar(40) Localidad
    }
    Prestador["Pacientes.Prestador"] {
        int ID PK "IDENTITY(1,1)"
        varchar(30) Nombre
        varchar(30) nombre_plan
    }
    Cobertura["Pacientes.Cobertura"] {
        int ID PK "IDENTITY(1,1)"
        varchar(max) Imagen_credencial
        int Nro_socio UK
        date Fecha_registro "DEFAULT GETDATE()"
        int ID_Prestador FK "→ Prestador.ID"
    }
    Paciente["Pacientes.Paciente"] {
        int ID PK "IDENTITY(1,1)"
        varchar(80) Nombre
        varchar(80) Apellido
        varchar(20) Apellido_materno
        date Fecha_nac
        varchar(20) Tipo_doc
        int Nro_doc UK "CHECK > 0"
        char(9) Sexo "CHECK Masculino/Femenino"
        varchar(15) Genero
        varchar(20) Nacionalidad
        varchar(max) Foto_perfil
        varchar(30) Mail
        char(14) Tel_fijo "CHECK formato (999) 999-9999"
        int Tel_alternativo "CHECK > 0"
        int Tel_laboral "CHECK > 0"
        date Fecha_registro "DEFAULT GETDATE()"
        date Fecha_actualizacion
        int Usuario_actualizacion FK "→ Usuario.ID"
        int ID_domicilio FK "→ Domicilio.ID"
        int ID_cobertura FK "→ Cobertura.ID"
    }
    Estudio["Gestion.Estudio"] {
        int ID PK "IDENTITY(1,1)"
        varchar(50) Area
        varchar(80) Nombre
        varchar(50) Prestador "texto, sin FK"
        varchar(50) Nombre_plan
        int Porcentaje_cobertura "CHECK 0 a 100"
        int Costo "CHECK >= 0"
        bit Autorizado "1 = requiere autorización"
    }
    Estudio_por_paciente["Gestion.Estudio_por_paciente"] {
        int ID_estudio PK, FK "→ Estudio.ID"
        int ID_paciente PK, FK "→ Paciente.ID"
        date fecha
        varchar(max) Documento_resultado
        varchar(max) Imagen_resultado
    }

    Especialidad |o--o{ Medico : "agrupa"
    Medico ||--o{ Dias_por_sede : "atiende en"
    Sede ||--o{ Dias_por_sede : "recibe a"
    Dias_por_sede |o--o{ Turno : "genera"
    Estado_turno |o--o{ Turno : "estado de"
    Tipo_turno |o--o{ Turno : "tipo de"
    Turno ||--o{ Reserva : "se reserva en"
    Paciente ||--o{ Reserva : "reserva"
    Domicilio |o--o{ Paciente : "domicilio de"
    Cobertura |o--o{ Paciente : "cubre a"
    Prestador |o--o{ Cobertura : "emite"
    Usuario |o--o{ Paciente : "actualiza"
    Paciente ||--o{ Estudio_por_paciente : "se realiza"
    Estudio ||--o{ Estudio_por_paciente : "se aplica en"
```

### Esquemas y tablas

Los objetos se organizan en **cuatro esquemas** según el área funcional:

| Esquema | Tabla | Descripción |
|---|---|---|
| `Medicos` | `Especialidad` | Catálogo de especialidades médicas (nombre único). |
| | `Medico` | Profesionales, con número de matrícula único y su especialidad. |
| `Hospital` | `Sede` | Sedes de atención de la clínica. |
| `Pacientes` | `Paciente` | Datos personales, contacto, domicilio, cobertura y auditoría. |
| | `Domicilio` | Dirección del paciente (calle, número, piso, CP, localidad, provincia, país). |
| | `Cobertura` | Credencial y número de socio del paciente con un prestador. |
| | `Prestador` | Obras sociales y prepagas con sus planes. |
| | `Usuario` | Usuario que registra o actualiza datos del paciente. |
| `Gestion` | `Dias_por_sede` | Qué médico atiende en qué sede, qué día y desde qué hora (turnos de 15 min). |
| | `Turno` | Turno médico: fecha, hora, médico, sede, estado y tipo. |
| | `Estado_turno` | Disponible, Pendiente, Atendido, Ausente o Cancelado. |
| | `Tipo_turno` | Presencial o Virtual. |
| | `Reserva` | Relación paciente ↔ turno (facilita reservar y liberar turnos). |
| | `Estudio` | Estudios clínicos con área, prestador, plan, % de cobertura, costo y si requiere autorización. |
| | `Estudio_por_paciente` | Estudios realizados por cada paciente, con resultados. |

---

## 🧠 Conceptos desarrollados

### 1. Modelado relacional y DDL
- **Creación idempotente de la base:** si `CureSA` existe, se elimina y se vuelve a crear, así el script se puede ejecutar varias veces.
- **Nivel de compatibilidad** fijado en 140 (SQL Server 2017), necesario para funciones como `OPENJSON`.
- **Esquemas** (`CREATE SCHEMA`) para separar lógicamente los componentes del sistema: `Pacientes`, `Medicos`, `Hospital` y `Gestion`.

### 2. Integridad de datos mediante restricciones
- **Claves primarias** simples con `IDENTITY(1,1)` y **claves compuestas** en las tablas intermedias (`Dias_por_sede`, `Reserva`, `Estudio_por_paciente`).
- **Claves foráneas** con nombre explícito (`FK1Medico`, `FK2Turno`, etc.), incluida una **FK compuesta** de `Turno` hacia `Dias_por_sede`.
- **`UNIQUE`** sobre claves naturales: matrícula del médico, número de documento, número de socio y nombre de especialidad.
- **`CHECK`** para validar dominios:
  - Valores permitidos: estados de turno, tipo de turno (`Presencial`/`Virtual`) y sexo.
  - Rangos: porcentaje de cobertura `BETWEEN 0 AND 100`, costo `>= 0`, números positivos.
  - **Patrones con `LIKE`**: el teléfono fijo debe respetar el formato `(999) 999-9999`.
- **`DEFAULT`**: fechas de registro con `GETDATE()` y estado de turno `'Disponible'`.

### 3. Relaciones muchos a muchos
Se resuelven con tablas intermedias:
- **Médico ↔ Sede** mediante `Dias_por_sede`, que además guarda el día y la hora de inicio.
- **Paciente ↔ Turno** mediante `Reserva`, que permite reservar o anular sin tocar el turno en sí.
- **Paciente ↔ Estudio** mediante `Estudio_por_paciente`, con los resultados del estudio.

### 4. Importación masiva (ETL) de archivos externos
Cada maestro tiene su propio stored procedure de importación, que recibe la **ruta del archivo como parámetro**:
- **CSV con `BULK INSERT`** (separador `;`, salteando la fila de encabezado).
- **JSON con `OPENROWSET(BULK ..., SINGLE_CLOB)` + `OPENJSON ... WITH`**, mapeando propiedades con espacios en el nombre (`$."Porcentaje Cobertura"`).
- **SQL dinámico** (`sp_executesql`), porque `BULK INSERT` y `OPENROWSET` no aceptan la ruta como variable.
- **Tablas temporales** (`#Temporal`) como *staging area*: primero se carga el archivo crudo y después se transforma y se inserta en las tablas definitivas.

### 5. Carga incremental de novedades
La consigna pide que cada mes se puedan importar archivos de novedades con la misma estructura. Por eso cada importación **solo inserta los registros nuevos** y evita duplicados con `NOT IN` / `NOT EXISTS` sobre la clave natural:
- Médicos por número de matrícula; especialidades por nombre.
- Pacientes por tipo y número de documento.
- Prestadores por la combinación prestador + plan.
- Sedes por nombre.
- Estudios por área + nombre + prestador + plan.

### 6. Transformación y limpieza de datos
Los archivos fuente no se modifican: las correcciones se hacen en el código SQL.
- **Normalización:** especialidades y domicilios se extraen del CSV a sus propias tablas (`SELECT DISTINCT`) y luego se vinculan por `JOIN`.
- **Conversión de fechas:** `CONVERT(date, fecha, 103)` pasa del formato `DD/MM/YYYY` del CSV a `date`.
- **Composición de campos:** la dirección de la sede se arma concatenando dirección, localidad y provincia.
- **Filtrado de registros incompletos:** se descartan estudios sin nombre o sin área.

### 7. Lógica de negocio con stored procedures
`Gestion.Eliminar_cobertura` implementa la baja de un convenio con un prestador. Usa **CTEs** (`WITH`), **subconsultas anidadas** y un orden de operaciones que respeta las claves foráneas (ver [detalle](#gestioneliminar_cobertura-id)).

### 8. Exportación a XML
`Gestion.Turnos_atendidos` es una **función escalar** que devuelve un XML con `FOR XML RAW('Turno'), ELEMENTS XSINIL`. Usa varios `JOIN` y conserva los valores nulos como `xsi:nil="true"`.

---

## ⚙️ Objetos programables

### Procedimientos de importación

| Procedimiento | Origen | Destino |
|---|---|---|
| `Gestion.Insertar_medicos @filepath` | `Medicos.csv` | `Medicos.Especialidad`, `Medicos.Medico` |
| `Gestion.Insertar_pacientes @filepath` | `Pacientes.csv` | `Pacientes.Domicilio`, `Pacientes.Paciente` |
| `Gestion.Insertar_prestadores @filepath` | `Prestador.csv` | `Pacientes.Prestador` |
| `Gestion.Insertar_sedes @filepath` | `Sedes.csv` | `Hospital.Sede` |
| `Gestion.Insertar_estudios @filepath` | `Centro_Autorizaciones.Estudios clinicos.json` | `Gestion.Estudio` |

### `Gestion.Eliminar_cobertura @id`

Regla de negocio: *si la alianza comercial con un prestador deja de estar vigente, los turnos de sus pacientes se anulan y pasan a estado disponible.*

1. Verifica que la cobertura exista (si no existe, informa `Cobertura no existente.`).
2. Pasa a **Disponible** todos los turnos reservados por pacientes con esa cobertura.
3. Elimina las **reservas** de esos pacientes.
4. Deja a los pacientes **sin cobertura** (`ID_cobertura = NULL`).
5. Elimina la **cobertura**.

### `Gestion.Turnos_atendidos(@obra_social, @fecha_inicio, @fecha_fin)`

Genera el informe XML de turnos **atendidos** que se envía a una obra social dentro de un rango de fechas. Incluye apellido, nombre y DNI del paciente, nombre y matrícula del médico, fecha, hora y especialidad.

```xml
<Turno xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
  <Apellido>Figueroa</Apellido>
  <nombre_paciente>Rosario Paz</nombre_paciente>
  <Nro_doc>28321022</Nro_doc>
  <nombre_medico>Dr. BEVACQUA</nombre_medico>
  <Nro_matricula>119918</Nro_matricula>
  <Fecha>2011-06-26</Fecha>
  <Hora xsi:nil="true"/>
  <Nombre>ALERGIA</Nombre>
</Turno>
```

---

## 🚀 Cómo ejecutarlo

### Requisitos
- **SQL Server 2017** o superior (compatibilidad 140, necesaria para `OPENJSON`).
- **SQL Server Management Studio** (opcional: se puede abrir `TP INTEGRADOR.ssmssln`).
- Permisos para `BULK INSERT` / `OPENROWSET` (rol `bulkadmin` o `sysadmin`).

### Pasos
1. Copiar los archivos de `Importar/` a **`C:\importar\`**, que es la ruta que usa el script de pruebas. La ruta debe ser accesible para el **servicio de SQL Server**, no solo para el usuario.
2. Ejecutar `Script_creacion_objetos.sql` para crear la base `CureSA`, sus esquemas, tablas, procedimientos y la función.
3. Ejecutar `Script_testing.sql` para importar los datos y probar las reglas de negocio.

> ⚠️ `Script_creacion_objetos.sql` **elimina y recrea** la base `CureSA` si ya existe.

Ejemplo de uso:

```sql
USE CureSA;

EXEC Gestion.Insertar_medicos   'C:\importar\Medicos.csv';
EXEC Gestion.Insertar_pacientes 'C:\importar\Pacientes.csv';
EXEC Gestion.Insertar_estudios  'C:\importar\Centro_Autorizaciones.Estudios clinicos.json';

SELECT Gestion.Turnos_atendidos('Medicus', '20110625', '20221219');
```

---

## 🧪 Pruebas

`Script_testing.sql` verifica paso a paso:

- **Importaciones:** ejecuta cada procedimiento y consulta las tablas resultantes con sus `JOIN`.
- **`Eliminar_cobertura`:** crea dos coberturas, turnos pendientes y reservas. Después elimina la cobertura 1 y comprueba que:
  - la cobertura ya no existe,
  - la reserva fue eliminada,
  - el turno volvió a **Disponible**,
  - el paciente quedó sin cobertura,
  - una segunda eliminación responde `Cobertura no existente.`
- **`Turnos_atendidos`:** genera el XML con distintos rangos de fechas (dos resultados, uno, ninguno) y con un prestador sin turnos.

---

## 👥 Integrantes

**Grupo 14, Bases de Datos Aplicadas**

- Tiago Giannotti
- Estefanía Huergo
- Alejandro Maudet
- Julián Naspleda

📅 Fecha de entrega: 14/11/2023
