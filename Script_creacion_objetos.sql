USE master
GO

--CREACIÓN DE OBJETOS

--Cree la base de datos, entidades y relaciones. Incluya restricciones y claves.

IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'CureSA')
	CREATE DATABASE CureSA
ELSE
BEGIN
	DROP DATABASE CureSA
	CREATE DATABASE CureSA
END
GO

ALTER DATABASE CureSA 
SET COMPATIBILITY_LEVEL = 140
GO

USE CureSA
GO

-- Genere esquemas para organizar de forma lógica los componentes del sistema y aplique esto en la creación de objetos. 

CREATE SCHEMA Pacientes
GO

CREATE SCHEMA Medicos
GO

CREATE SCHEMA Hospital
GO

CREATE SCHEMA Gestion
GO

--Cree la base de datos, entidades y relaciones. Incluya restricciones y claves. 

CREATE TABLE Medicos.Especialidad
(
	ID int identity (1,1) CONSTRAINT PKEspecialidad PRIMARY KEY,
	Nombre varchar (30) UNIQUE
)
GO

CREATE TABLE Medicos.Medico
(
	ID int identity (1,1) CONSTRAINT PKMedico PRIMARY KEY,
	Nombre varchar(20),
	Apellido varchar (20),
	Nro_matricula int UNIQUE,
	ID_especialidad int CONSTRAINT FK1Medico FOREIGN KEY REFERENCES Medicos.Especialidad (ID)
)
GO

CREATE TABLE Hospital.Sede
(
	ID int identity (1,1) CONSTRAINT PKSede PRIMARY KEY,
	Nombre varchar (20),
	Direccion varchar(max)
)
GO

CREATE TABLE Gestion.Dias_por_sede
(
	ID_sede int,
	ID_medico int,
	Dia varchar (15),
	Hora_inicio time,
	CONSTRAINT PKDias_por_sede PRIMARY KEY (ID_sede, ID_medico),
	CONSTRAINT FK1Dias_por_sede FOREIGN KEY (ID_sede) REFERENCES Hospital.Sede (ID),
	CONSTRAINT FK2Dias_por_sede FOREIGN KEY (ID_medico) REFERENCES Medicos.Medico (ID)
)
GO

CREATE TABLE Gestion.Estado_turno
(
	ID int identity (1,1) CONSTRAINT PKEstado_turno PRIMARY KEY,
	Nombre varchar (10) DEFAULT 'Disponible' CHECK (Nombre LIKE 'Disponible' OR Nombre LIKE 'Pendiente' OR Nombre LIKE 'Atendido' OR Nombre LIKE 'Ausente' OR Nombre LIKE 'Cancelado')
)
GO

CREATE TABLE Gestion.Tipo_turno
(
	ID int identity (1,1) CONSTRAINT PKTipo_turno PRIMARY KEY,
	Nombre varchar (10) CHECK (Nombre LIKE 'Presencial' OR Nombre LIKE 'Virtual')
)
GO

CREATE TABLE Gestion.Turno
(
	ID int identity (1,1) CONSTRAINT PKTurno PRIMARY KEY,
	Fecha date,
	Hora time,
	ID_medico int,
	ID_sede int,
	ID_estado_turno int CONSTRAINT FK1Turno FOREIGN KEY REFERENCES Gestion.Estado_turno (ID),
	ID_tipo_turno int CONSTRAINT FK2Turno FOREIGN KEY REFERENCES Gestion.Tipo_turno (ID),
	CONSTRAINT FK3Turno FOREIGN KEY (ID_medico, ID_sede) REFERENCES Gestion.Dias_por_sede (ID_sede, ID_medico)
)
GO

CREATE TABLE Pacientes.Usuario
(
	ID int identity (1,1) CONSTRAINT PKUsuario PRIMARY KEY,
	Contraseña varchar(30),
	Fecha_creacion date DEFAULT GETDATE()
)
GO

CREATE TABLE Pacientes.Domicilio --asumo que cada paciente puede tener un único domicilio para nuestra base de datos.
(
	ID int identity (1,1) CONSTRAINT PKDomicilio PRIMARY KEY,
	Calle varchar(80),
	Numero int CHECK (Numero > 0),
	Piso varchar(20),
	Departamento varchar(10),
	Cod_postal int,
	Pais varchar(30),
	Provincia varchar(40),
	Localidad varchar(40)
)
GO

CREATE TABLE Pacientes.Prestador
(
	ID int identity (1,1) CONSTRAINT PKPrestador PRIMARY KEY,
	Nombre varchar(30),
	nombre_plan varchar(30)
)
GO

CREATE TABLE Pacientes.Cobertura
(
	ID int identity (1,1) CONSTRAINT PKCobertura PRIMARY KEY,
	Imagen_credencial varchar(max),
	Nro_socio int UNIQUE,
	Fecha_registro date DEFAULT GETDATE(),
	ID_Prestador int CONSTRAINT FK1Cobertura FOREIGN KEY REFERENCES Pacientes.Prestador (ID)
)
GO

CREATE TABLE Pacientes.Paciente
(
	ID int identity (1,1) CONSTRAINT PKPaciente PRIMARY KEY,
	Nombre varchar(80),
	Apellido varchar(80),
	Apellido_materno varchar(20),
	Fecha_nac date,
	Tipo_doc varchar(20),
	Nro_doc int UNIQUE CHECK (Nro_doc > 0),
	Sexo char(9) CHECK (Sexo LIKE 'Masculino' or Sexo LIKE 'Femenino'),
	Genero varchar (15),
	Nacionalidad varchar(20),
	Foto_perfil varchar(max),
	Mail varchar(30),
	Tel_fijo char(14) CHECK (Tel_fijo LIKE '([0-9][0-9][0-9]) [0-9][0-9][0-9]-[0-9][0-9][0-9][0-9]'),
	Tel_alternativo int CHECK (Tel_alternativo > 0),
	Tel_laboral int CHECK (Tel_laboral > 0),
	Fecha_registro date DEFAULT GETDATE(),
	Fecha_actualizacion date,
	Usuario_actualizacion int CONSTRAINT FK1Paciente FOREIGN KEY REFERENCES Pacientes.Usuario(ID),
	ID_domicilio int CONSTRAINT FK2Paciente FOREIGN KEY REFERENCES Pacientes.Domicilio (ID),
	ID_cobertura int CONSTRAINT FK3Paciente FOREIGN KEY REFERENCES Pacientes.Cobertura (ID)
)
GO

CREATE TABLE Gestion.Estudio
(
	ID int identity (1,1) CONSTRAINT PKEstudio PRIMARY KEY,
	Area varchar(50),
	Nombre varchar(80),
	Prestador varchar(50),
	Nombre_plan varchar(50),
	Porcentaje_cobertura int CHECK (Porcentaje_cobertura BETWEEN 0 AND 100),
	Costo int CHECK (Costo >= 0),
	Autorizado bit, --1 SI, 0 NO
)
GO

CREATE TABLE Gestion.Estudio_por_paciente
(
	ID_estudio int,
	ID_paciente int,
	fecha date,
	Documento_resultado varchar(max),
	Imagen_resultado varchar(max),
	CONSTRAINT PKEstudio_por_paciente PRIMARY KEY (ID_estudio, ID_paciente),
	CONSTRAINT FK1Estudio_por_paciente FOREIGN KEY (ID_estudio) REFERENCES Gestion.Estudio (ID),
	CONSTRAINT FK2Estudio_por_paciente FOREIGN KEY (ID_paciente) REFERENCES Pacientes.Paciente (ID)
)

CREATE TABLE Gestion.Reserva --tabla hecha para que sea más simple agregar o eliminar reservas de turnos.
(
	ID_paciente int,
	ID_turno int,
	CONSTRAINT PKReserva PRIMARY KEY (ID_paciente,ID_turno),
	CONSTRAINT FK1Reserva FOREIGN KEY (ID_paciente) REFERENCES Pacientes.Paciente (ID),
	CONSTRAINT FK2Reserva FOREIGN KEY (ID_turno) REFERENCES Gestion.Turno (ID)
)
GO

/*
Los prestadores están conformados por Obras Sociales y Prepagas con las cuales se establece
una alianza comercial. Dicha alianza puede finalizar en cualquier momento, por lo cual debe
poder ser actualizable de forma inmediata si el contrato no está vigente. En caso de no estar
vigente el contrato, deben ser anulados todos los turnos de pacientes que se encuentren
vinculados a esa prestadora y pasar a estado disponible.
*/

CREATE OR ALTER PROCEDURE Gestion.Eliminar_cobertura @id int
AS
BEGIN
IF EXISTS (SELECT 1 FROM Pacientes.Cobertura
		   WHERE ID = @ID)
BEGIN
	WITH CTE (ID_paciente) --ids de los pacientes cuya cobertura finalizó su alianza con el hospital.
	AS
	(
		SELECT P.ID
		FROM Pacientes.Paciente P
		WHERE P.ID_cobertura = @id
	)
	UPDATE Gestion.Turno 
	SET ID_estado_turno = (SELECT E.ID
						   FROM Gestion.Estado_turno E
						   WHERE E.Nombre = 'Disponible')
	WHERE ID IN (SELECT R.ID_turno
				 FROM Gestion.Reserva R
				 WHERE R.ID_paciente IN (SELECT *
										 FROM CTE));
	WITH CTE2 (ID_paciente)
	AS
	(
		SELECT P.ID
		FROM Pacientes.Paciente P
		WHERE P.ID_cobertura = @id
	)
	DELETE FROM Gestion.Reserva
	WHERE ID_paciente IN (SELECT *
						  FROM CTE2)

	UPDATE Pacientes.Paciente
	SET ID_cobertura = NULL
	WHERE ID_cobertura = @id

	DELETE FROM Pacientes.Cobertura
	WHERE ID = @id
	PRINT 'Cobertura eliminada.';
END
ELSE
	PRINT 'Cobertura no existente.'

END

GO

/*
Se requiere que importe toda la información antes mencionada a la base de datos. Genere los
objetos necesarios (store procedures, funciones, etc.) para importar los archivos antes
mencionados. Tenga en cuenta que cada mes se recibirán archivos de novedades con la misma
estructura pero datos nuevos para agregar a cada maestro. Considere este comportamiento al
generar el código. Debe admitir la importación de novedades periódicamente.
La estructura/esquema de las tablas a generar será decisión suya. Puede que deba realizar
procesos de transformación sobre los maestros recibidos para adaptarlos a la estructura
requerida.
Los archivos CSV/JSON no deben modificarse. En caso de que haya datos mal cargados,
incompletos, erróneos, etc., deberá contemplarlo y realizar las correcciones en el fuente SQL.
(Sería una excepción si el archivo está malformado y no es posible interpretarlo como JSON o
CSV). Documente las correcciones que haga indicando número de línea, contenido previo y
contenido nuevo. Esto se cotejará para constatar que cumpla correctamente la consigna.
*/

CREATE OR ALTER PROCEDURE Gestion.Insertar_medicos @filepath varchar(max)
AS
BEGIN
DECLARE @SQL nvarchar(max)
CREATE TABLE #Temporal
(
	nombre varchar(30),
	apellido varchar(30),
	especialidad varchar(30),
	nro_colegiado int
)
SET @SQL= '
BULK INSERT #Temporal
FROM ''' + @filepath + '''
WITH (
		FIRSTROW = 2,
		FIELDTERMINATOR = '';'',
		ROWTERMINATOR = ''\n''
	 )'
EXEC sp_executesql @SQL
INSERT INTO Medicos.Especialidad --agregamos las especialidades nuevas a la tabla de especialidades.
SELECT DISTINCT T.especialidad
FROM #Temporal T
WHERE T.especialidad NOT IN (SELECT E.Nombre
							 FROM Medicos.Especialidad E)

INSERT INTO Medicos.Medico --agregamos los nuevos médicos.
SELECT T.nombre,T.apellido,T.nro_colegiado,E.ID
FROM #Temporal T JOIN Medicos.Especialidad E ON T.especialidad LIKE E.Nombre
WHERE T.nro_colegiado NOT IN (SELECT M.Nro_matricula
							  FROM Medicos.Medico M)

DROP TABLE #Temporal
END
GO

CREATE OR ALTER PROCEDURE Gestion.Insertar_pacientes @filepath varchar(max)
AS
BEGIN
DECLARE @SQL nvarchar(max)
CREATE TABLE #Temporal
(
	nombre varchar(80),
	apellido varchar(30),
	fecha_nac varchar(20),
	tipo_doc varchar(30),
	nro_doc int,
	sexo varchar(10),
	genero varchar(20),
	tel_fijo char(14),
	nacionalidad varchar(30),
	mail varchar(30),
	direccion varchar(80),
	localidad varchar(40),
	provincia varchar(40)
)
SET @SQL= '
BULK INSERT #Temporal
FROM ''' + @filepath + '''
WITH (
		FIRSTROW = 2,
		FIELDTERMINATOR = '';'',
		ROWTERMINATOR = ''\n''
	 )'
EXEC sp_executesql @SQL

INSERT INTO Pacientes.Domicilio (Calle, Localidad, Provincia) --ingreso domicilios.
SELECT DISTINCT T.direccion, T.localidad, T.provincia
FROM #Temporal T

INSERT INTO Pacientes.Paciente (Nombre,Apellido,Fecha_nac,Tipo_doc,Nro_doc,Sexo,Genero,Tel_fijo,Nacionalidad,Mail,ID_domicilio)
SELECT T.nombre, T.apellido, CONVERT(date,T.fecha_nac,103), T.tipo_doc, T.nro_doc, T.sexo, T.genero, T.tel_fijo, T.nacionalidad, T.mail, D.ID
FROM #Temporal T JOIN Pacientes.Domicilio D ON (T.direccion LIKE D.Calle AND T.localidad LIKE D.Localidad AND T.provincia LIKE D.Provincia)
WHERE NOT EXISTS (SELECT *
				  FROM Pacientes.Paciente P
				  WHERE P.Tipo_doc = T.tipo_doc AND P.Nro_doc = T.nro_doc)
--Tuvimos que adaptar la fecha del CSV que estaba en formato DD/MM/YYYY a la de nuestra base de datos que es YYYY-MM-DD.

DROP TABLE #Temporal
END
GO

CREATE OR ALTER PROCEDURE Gestion.Insertar_prestadores @filepath varchar(max)
AS
BEGIN
DECLARE @SQL nvarchar(max)
CREATE TABLE #Temporal
(
	nombre varchar(80),
	nombre_plan varchar(80)
)
SET @SQL= '
BULK INSERT #Temporal
FROM ''' + @filepath + '''
WITH (
		FIRSTROW = 2,
		FIELDTERMINATOR = '';'',
		ROWTERMINATOR = ''\n''
	 )'
EXEC sp_executesql @SQL

INSERT INTO Pacientes.Prestador --agregamos los prestadores nuevos a la tabla de prestadores.
SELECT DISTINCT T.nombre, T.nombre_plan
FROM #Temporal T
WHERE T.nombre + T.nombre_plan NOT IN (SELECT P.Nombre + P.nombre_plan
									   FROM Pacientes.Prestador P)
DROP TABLE #Temporal

END
GO 

CREATE OR ALTER PROCEDURE Gestion.Insertar_sedes @filepath varchar(max)
AS
BEGIN
DECLARE @SQL nvarchar(max)
CREATE TABLE #Temporal
(
	nombre varchar(80),
	direccion varchar(80),
	localidad varchar(80),
	provincia varchar(80)
)
SET @SQL= '
BULK INSERT #Temporal
FROM ''' + @filepath + '''
WITH (
		FIRSTROW = 2,
		FIELDTERMINATOR = '';'',
		ROWTERMINATOR = ''\n''
	 )'
EXEC sp_executesql @SQL

INSERT INTO Hospital.Sede --agregamos las sedes nuevas a la tabla de sedes.
SELECT DISTINCT T.nombre, T.direccion + ',' + T.localidad + ' (' + T.provincia + ')'
FROM #Temporal T
WHERE T.nombre NOT IN (SELECT S.Nombre
					   FROM Hospital.Sede S)

END
GO

CREATE OR ALTER PROCEDURE Gestion.Insertar_estudios @filepath varchar(max)
AS
BEGIN
DECLARE @SQL nvarchar(max)
CREATE TABLE #Temporal
(
	Area varchar(50),
	Nombre varchar(80),
	Prestador varchar(50),
	Nombre_plan varchar(50),
	Porcentaje_cobertura int,
	Costo int,
	Autorizado bit, --1 SI, 0 NO
)

SET @SQL= '
INSERT INTO #Temporal (Area, Nombre, Prestador, Nombre_plan, Porcentaje_cobertura, Costo, Autorizado)
SELECT Area, Nombre, Prestador, Nombre_plan, Porcentaje_cobertura, Costo, Autorizado
FROM OPENROWSET (BULK '''+ @filepath +''', SINGLE_CLOB) AS JsonFile
CROSS APPLY OPENJSON(JsonFile.BulkColumn)
WITH (
		Area varchar(50) ''$."Area"'',
		Nombre varchar(80) ''$."Estudio"'',
		Prestador varchar(50) ''$."Prestador"'',
		Nombre_plan varchar(50) ''$."Plan"'',
		Porcentaje_cobertura int ''$."Porcentaje Cobertura"'',
		Costo int ''$."Costo"'',
		Autorizado bit ''$."Requiere autorizacion"''
	)'
EXEC sp_executesql @SQL

INSERT INTO Gestion.Estudio --agregamos los estudios nuevos a la tabla de estudios.
SELECT DISTINCT T.Area, T.Nombre, T.Prestador, T.Nombre_plan, T.Porcentaje_cobertura, T.Costo, T.Autorizado
FROM #Temporal T
WHERE NOT EXISTS (SELECT 1
				  FROM Gestion.Estudio E
				  WHERE E.Area = T.Area AND E.Nombre = T.Nombre AND E.Prestador = T.Prestador AND E.Nombre_plan = T.Nombre_plan)
AND T.Nombre IS NOT NULL
AND T.Area IS NOT NULL

DROP TABLE #Temporal

END
GO  

/*
Adicionalmente se requiere que el sistema sea capaz de generar un archivo XML detallando los
turnos atendidos para informar a la Obra Social. El mismo debe constar de los datos del paciente
(Apellido, nombre, DNI), nombre y matrícula del profesional que lo atendió, fecha, hora,
especialidad. Los parámetros de entrada son el nombre de la obra social y un intervalo de fechas.
*/

CREATE OR ALTER FUNCTION Gestion.Turnos_atendidos (@obra_social varchar(80), @fecha_inicio date, @fecha_fin date)
RETURNS varchar(max)
AS
BEGIN
DECLARE @xml varchar(max)

SET @xml=(SELECT P.Apellido, P.Nombre nombre_paciente, P.Nro_doc, M.Nombre nombre_medico, M.Nro_matricula, T.Fecha, T.Hora, E.Nombre
		  FROM Gestion.Turno T JOIN Gestion.Reserva R ON R.ID_turno = T.ID
								JOIN Pacientes.Paciente P ON P.ID = R.ID_paciente
								JOIN Pacientes.Cobertura C ON C.ID = P.ID_cobertura
								JOIN Pacientes.Prestador Pr ON Pr.ID = C.ID_Prestador
								JOIN Medicos.Medico M ON M.ID = T.ID_medico
								JOIN Medicos.Especialidad E ON E.ID = M.ID_especialidad
								JOIN Gestion.Estado_turno ET ON ET.ID=T.ID_estado_turno
		  WHERE Pr.Nombre LIKE @obra_social
		  AND T.Fecha BETWEEN @fecha_inicio AND @fecha_fin
		  AND ET.Nombre LIKE 'Atendido'
		  FOR xml RAW ('Turno'), ELEMENTS XSINIL)
RETURN @xml
END
