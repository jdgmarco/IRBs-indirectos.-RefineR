# =====================================================================
# Intervalos de referencia del hemograma con refineR
# Versión para el Hospital de San Juan, a partir de la v9 de La Paz
#
# El cálculo es el mismo que en la v9 (un resultado por paciente, refineR por
# grupo de sexo y edad, y fusión de grupos por variación biológica).
# Lo que cambia es la lectura de los datos. Todo lo que depende del hospital
# está en el APARTADO A y no hace falta tocar nada más.
# =====================================================================

# =====================================================================
# APARTADO A. DATOS DE SAN JUAN
# Preparado para la "Consulta de resultados avanzada" del SIL, que saca una
# fila por petición y una columna por prueba.
# =====================================================================
CENTRO_NOMBRE  <- "San_Juan"

# --- Carpeta de los datos ---
# Aquí se pone la exportación y aquí se guardan los resultados. Tiene que estar
# en el ordenador del hospital, FUERA de la carpeta del script (que está ligada
# a GitHub) y fuera de OneDrive, Dropbox o similares. Si no, el script se para.
CARPETA_DATOS  <- "C:/IRB_hemograma_datos"
DATA_CSV       <- file.path(CARPETA_DATOS, "exportacion_hemograma.csv")
CSV_CODIF      <- "latin1"       # si las tildes salen mal, probar "UTF-8-BOM"

# "AUTO" prueba día/mes/año, mes/día/año y año/mes/día con todas las fechas del
# archivo y usa el único que sirve. Si hay dudas se para y hay que ponerlo a
# mano, por ejemplo "%d/%m/%Y" o "%m/%d/%Y".
FORMATO_FECHA  <- "AUTO"

# --- Columnas que se leen. Todas las demás se ignoran y no se cargan en R ---
COL_PATIENT_ID <- "Nº Historia"        # solo para quedarse con un resultado por paciente
COL_SEX_DATA   <- "Sexo"
COL_FECHA_NAC  <- "Fecha nacimiento"
COL_FECHA_EXT  <- "Fecha"
COL_CENTRO     <- "Procedencia"
COL_GFH        <- "Servicio"
COL_URGENTE    <- NULL                 # la exportación no trae la urgencia. Si se añade, poner aquí el nombre de la columna
VALORES_URGENTE <- c("N")              # valor de las peticiones NO urgentes (solo si hay COL_URGENTE)

# --- Sexo ---
# La "M" se toma como mujer (H/M). Está deducido del ejemplo, hay que confirmarlo
# con San Juan. Si en los datos aparece algún valor que no está en estas listas
# (por ejemplo "F"), el script se para.
VALORES_HOMBRE <- c("H", "V", "HOMBRE", "VARON", "VARÓN")
VALORES_MUJER  <- c("M", "MUJER")

# --- Atención Primaria ---
# Se incluyen las procedencias que empiezan por "CAP". En la hoja
# Centros_y_servicios del Excel sale la lista de las que entran y las que no.
# Para añadir más, por ejemplo "^CAP |^CONSULTORIO ".
PATRON_PRIMARIA <- "^CAP "

# --- Servicios que se excluyen (Hematología y Oncología) ---
PATRON_SERVICIOS_EXCLUIR <- "HEMATO|\\bONCO|RADIOONCO"

# --- Columna de cada prueba ---
# A la izquierda el código que usan las tablas (no tocar). A la derecha, el
# nombre de la columna en la exportación, tal cual.
EQUIV_PRUEBAS <- list(
  "120040" = "HEMATIES",                     # x10^6/uL
  "120050" = "HEMOGLOBINA",                  # g/dL
  "120070" = "HEMATOCRITO",                  # %
  "120080" = "VOLUMEN CORPUSCULAR MEDIO",    # fL
  "120090" = "MCH",                          # pg
  "120100" = "MCHC",                         # g/dL
  "120130" = "RDW-CV",                       # %  (el RDW-SD va en fL, no es comparable)
  "120500" = "LEUCOCITOS",                   # x10^3/uL
  "120550" = "NEUTROFILOS %",                # %
  "120570" = "LINFOCITOS%",                  # %
  "120590" = "MONOCITOS%",                   # %
  "120610" = "EOSINOFILOS%",                 # %
  "120630" = "BASOFILOS%",                   # %
  "120740" = "NEUTROFILOS",                  # x10^3/uL
  "120750" = "LINFOCITOS",                   # x10^3/uL
  "120760" = "MONOCITOS",                    # x10^3/uL
  "120770" = "EOSINÓFILOS",                  # x10^3/uL
  "120780" = "BASÓFILOS",                    # x10^3/uL
  "120810" = "PLAQUETAS",                    # x10^3/uL
  "120820" = "MPV"                           # fL
)

# --- Versión de refineR ---
# Tiene que ser la misma en los dos hospitales para poder comparar.
VERSION_REFINER <- "2.0.0"

# =====================================================================
# APARTADO B. CRITERIOS ACORDADOS (iguales en los dos hospitales, no tocar)
# =====================================================================

PLAN_XLS    <- "tablas/Grupos_sexo_edad_hemograma.xlsx"

STAMP <- format(Sys.time(), "%Y%m%d_%H%M")
DIR_SALIDA <- file.path(CARPETA_DATOS, "resultados")
SALIDA_XLSX_STAMPED <- file.path(DIR_SALIDA, paste0("Resultado_IRB_hemograma_", CENTRO_NOMBRE, "_", STAMP, ".xlsx"))

# =====================================================
# --- MODO PRUEBA (FILTRAR UN SOLO PARÁMETRO) ---
# =====================================================
PROBAR_SOLO_UNA_PRUEBA    <- FALSE
# El plan de IRB se enlaza por código CodServolab.
# Si quieres probar por descripción, cambia PRUEBA_A_PROBAR_ES_CODIGO <- FALSE.
PRUEBA_A_PROBAR           <- "120040"
PRUEBA_A_PROBAR_ES_CODIGO <- TRUE

# Columnas internas que crea el script al pasar a una fila por resultado
COL_RESULT      <- "RESULTADO"
COL_MAG_CODE    <- "PRUEBA"
COL_TEST_CODE   <- ".Codigo_Prueba"

# --- CONTROL DE REPETICIONES POR PACIENTE ---
# USAR_UN_RESULTADO_POR_PACIENTE: TRUE = cada paciente aporta un único resultado.
# ALCANCE_DEDUP:
#   "PRUEBA" (recomendado): un resultado por paciente y MAGNITUD, elegido antes
#            de repartir en grupos. El paciente queda en el grupo de sexo/edad
#            que corresponda al resultado elegido. Evita que un mismo paciente
#            aparezca en dos tramos de edad y que, al fusionar tramos en la
#            fase 2, vuelva a contar dos veces.
#   "GRUPO"  (comportamiento v7): un resultado por paciente dentro de cada
#            grupo Prueba/Sexo/Edad. Al fusionar grupos se vuelve a deduplicar
#            sobre el conjunto unificado.
# Los resultados no numéricos, sin sexo o sin edad válida se descartan antes
# de elegir el resultado del paciente. Los identificadores ausentes se
# conservan como observaciones independientes.
USAR_UN_RESULTADO_POR_PACIENTE <- TRUE
ALCANCE_DEDUP                  <- "PRUEBA"   # "PRUEBA" o "GRUPO"
ESTRATEGIA_PACIENTE            <- "PRIMERO"  # "PRIMERO", "ULTIMO" o "ALEATORIO"

# --- VARIABLES DEL PLAN (Valores de Referencia) ---
PLAN_CODE       <- "CodServolab"
PLAN_DESC       <- "Metodo"
PLAN_SEX        <- "Sexo"
PLAN_TIME_UNIT  <- "Unidad de Tiempo"
PLAN_TIME_VAL   <- "Tiempo"
PLAN_VAL_INF    <- "ValInf"
PLAN_VAL_SUP    <- "ValSup"

# --- FILTROS (los valores se definen en el apartado A) ---
USE_URGENTE_FILTER <- !is.null(COL_URGENTE)   # solo peticiones no urgentes
USE_CENTRO_FILTER  <- TRUE                    # solo Atención Primaria
USE_GFH_EXCLUSION  <- TRUE                    # sin Hematología ni Oncología

# =====================================================
# --- FASE 2: CRITERIO DE PARTICIÓN POR VARIACIÓN BIOLÓGICA ---
# =====================================================
# Tabla externa (xlsx/xls/csv) con una fila por magnitud. Columnas:
#   CodServolab  -> mismo código que el plan IRB (obligatoria)
#   CVI          -> CV intraindividual en %  (necesario para "SESGO_BV")
#   CVG          -> CV interindividual en %  (necesario para "SESGO_BV" y "CVG")
#   Umbral_Pct   -> umbral directo en %      (solo para "TABLA", opcional)
#   Fuente       -> procedencia del dato, p. ej. "EFLM BVD 2026" (opcional)
EVALUAR_AGRUPACION <- TRUE
BV_TABLA           <- "tablas/Tabla_VB_IRB.xlsx"
BV_HOJA            <- 1          # solo para Excel
BV_CODE            <- "CodServolab"
BV_CVI             <- "CVI"
BV_CVG             <- "CVG"
BV_UMBRAL          <- "Umbral_Pct"
BV_FUENTE          <- "Fuente"

# Cómo se obtiene el umbral (%) con el que se compara la diferencia entre
# los límites de dos grupos:
#   "SESGO_BV" : umbral = k * sqrt(CVI^2 + CVG^2)  (especificación de sesgo
#                por VB; k = 0.125 óptimo, 0.25 deseable, 0.375 mínimo)
#   "CVG"      : umbral = FACTOR_CVG * CVG
#   "TABLA"    : umbral = columna Umbral_Pct de la tabla
CRITERIO_PARTICION   <- "SESGO_BV"
NIVEL_ESPECIFICACION <- "DESEABLE"   # "OPTIMO", "DESEABLE" o "MINIMO"
FACTOR_CVG           <- 1

# Diferencia entre grupos para cada límite:
#   100 * |L_A - L_B| / ((L_A + L_B) / 2)
# IC90 de la diferencia (método MOVER, Zou & Donner), a partir de los IC90 de
# cada grupo y asumiendo grupos independientes:
#   inferior = d - sqrt((A - A_inf)^2 + (B_sup - B)^2)
#   superior = d + sqrt((A_sup - A)^2 + (B - B_inf)^2)
#   (d = A - B; se expresa en % de la media de A y B)
# Prueba de equivalencia (TOST, alfa = 0,05): el límite es EQUIVALENTE
# (demostrada) si el IC90 de la diferencia queda entero dentro de ±umbral.
#
# REGLA_FUSION: cómo se decide, para cada límite, si los grupos difieren.
#   "VB" (recomendada): DIFERENTE si la diferencia supera el umbral VB;
#        EQUIVALENTE en caso contrario. La prueba de equivalencia se informa
#        en la tabla pero no decide.
#   "EQUIVALENCIA": EQUIVALENTE solo si se demuestra la equivalencia (IC90 de
#        la diferencia dentro de ±umbral). Si la diferencia supera el umbral,
#        DIFERENTE; si no lo supera pero el IC90 lo cruza, NO CONCLUYENTE
#        (no se fusiona). Muy exigente: con IC90 anchos no fusiona casi nada.
#   "VB_O_SOLAPAMIENTO": regla de v8, solo para reproducir resultados antiguos.
#        DIFERENTE solo si supera el umbral VB *y* los IC90 no se solapan.
#        No recomendada: fusiona límites que superan el umbral VB.
# Dos grupos se fusionan solo si TODOS los límites comparables son
# EQUIVALENTES. Basta con que uno no lo sea para mantenerlos separados.
REGLA_FUSION <- "VB"

# Fase 2a: sexo. Se compara H vs M en tramos de edad idénticos.
#   "POR_TRAMO": se decide tramo a tramo (p. ej. unificado en niños y separado en adultos).
#   "GLOBAL"   : solo se unifican sexos si TODOS los tramos comparables lo permiten.
EVALUAR_SEXO <- TRUE
MODO_SEXO    <- "POR_TRAMO"

# Fase 2b: edad. Se recorren los tramos contiguos de un mismo sexo (o de los
# tramos ya unificados H+M) de menor a mayor edad. Si el bloque acumulado y el
# tramo siguiente no difieren por encima del umbral, se fusionan, se recalcula
# el IRB con los datos unificados y el bloque resultante se compara con el
# siguiente tramo.
EVALUAR_EDAD <- TRUE
# TRUE = un tramo sin IRB por N insuficiente se une al tramo contiguo de su
# mismo sexo sin aplicar criterio VB (queda indicado en la tabla de evaluación).
FUSIONAR_TRAMOS_N_INSUFICIENTE <- FALSE

# --- GRÁFICAS OPCIONALES DE REFINE R ---
GENERAR_GRAFICAS_REFINER  <- FALSE
GRAFICAS_SOBRE            <- "FINALES"  # "FINALES" (tras fase 2) o "PRIMARIOS"
PRUEBA_GRAFICAS           <- "120040"
PRUEBA_GRAFICAS_ES_CODIGO <- TRUE  # FALSE = buscar por descripción/Metodo
SEXO_GRAFICAS             <- NULL  # NULL = todos; o c("M"), c("F"), c("M+F")
DIR_GRAFICAS              <- file.path(DIR_SALIDA, paste0("Graficas_RefineR_", STAMP))

# --- CONFIGURACIÓN ESTADÍSTICA Y VISUAL ---
MIN_N                <- 400
NBOOTSTRAP           <- 200
SEED_RAND            <- 1234
MODELO_REFINER       <- "BoxCox"  # "BoxCox", "modBoxCoxFast" o "modBoxCox"
USAR_BARRA_PROGRESO  <- TRUE
DEBUG                <- FALSE
SOLO_PREVIEW         <- FALSE   # TRUE = solo muestra N por grupo y para.

# --- ESTABILIDAD DE EJECUCIÓN ---
FORZAR_FUTURE_SECUENCIAL <- TRUE
PAUSA_ENTRE_REFINER      <- 0.5   # segundos de pausa tras cada findRI()
LIMPIAR_MEMORIA_CADA     <- 5     # ejecuta gc() cada X modelos calculados
# =====================================================

library(readxl)
library(writexl)
library(refineR)
library(dplyr)

# ---------- Versión de refineR ----------
VERSION_REFINER_USADA <- as.character(packageVersion("refineR"))
message("[INFO] Versión de refineR: ", VERSION_REFINER_USADA)
if (!is.null(VERSION_REFINER) && VERSION_REFINER_USADA != VERSION_REFINER) {
  stop("La versión instalada de refineR es la ", VERSION_REFINER_USADA, " y hace falta la ", VERSION_REFINER,
       ". En el README se explica cómo instalarla.")
}

# ---------- Validación de parámetros ----------
MODELOS_REFINER_VALIDOS <- c("BoxCox", "modBoxCoxFast", "modBoxCox")
if (!(MODELO_REFINER %in% MODELOS_REFINER_VALIDOS)) {
  stop("MODELO_REFINER debe ser uno de: ", paste(MODELOS_REFINER_VALIDOS, collapse = ", "))
}
ESTRATEGIA_PACIENTE <- toupper(trimws(ESTRATEGIA_PACIENTE))
if (!(ESTRATEGIA_PACIENTE %in% c("PRIMERO", "ULTIMO", "ALEATORIO"))) {
  stop("ESTRATEGIA_PACIENTE debe ser 'PRIMERO', 'ULTIMO' o 'ALEATORIO'.")
}
ALCANCE_DEDUP <- toupper(trimws(ALCANCE_DEDUP))
if (!(ALCANCE_DEDUP %in% c("PRUEBA", "GRUPO"))) {
  stop("ALCANCE_DEDUP debe ser 'PRUEBA' o 'GRUPO'.")
}
CRITERIO_PARTICION <- toupper(trimws(CRITERIO_PARTICION))
if (!(CRITERIO_PARTICION %in% c("SESGO_BV", "CVG", "TABLA"))) {
  stop("CRITERIO_PARTICION debe ser 'SESGO_BV', 'CVG' o 'TABLA'.")
}
NIVEL_ESPECIFICACION <- toupper(trimws(NIVEL_ESPECIFICACION))
K_SESGO <- c(OPTIMO = 0.125, DESEABLE = 0.25, MINIMO = 0.375)[NIVEL_ESPECIFICACION]
if (is.na(K_SESGO)) stop("NIVEL_ESPECIFICACION debe ser 'OPTIMO', 'DESEABLE' o 'MINIMO'.")
REGLA_FUSION <- toupper(trimws(REGLA_FUSION))
if (!(REGLA_FUSION %in% c("VB", "EQUIVALENCIA", "VB_O_SOLAPAMIENTO"))) {
  stop("REGLA_FUSION debe ser 'VB', 'EQUIVALENCIA' o 'VB_O_SOLAPAMIENTO'.")
}
if (REGLA_FUSION == "VB_O_SOLAPAMIENTO") {
  warning("REGLA_FUSION = 'VB_O_SOLAPAMIENTO' (regla v8): se fusionarán límites que superan ",
          "el umbral VB si sus IC90 se solapan. Úsala solo para reproducir resultados antiguos.")
}
MODO_SEXO <- toupper(trimws(MODO_SEXO))
if (!(MODO_SEXO %in% c("POR_TRAMO", "GLOBAL"))) stop("MODO_SEXO debe ser 'POR_TRAMO' o 'GLOBAL'.")
GRAFICAS_SOBRE <- toupper(trimws(GRAFICAS_SOBRE))

TEXTO_REGLA_FUSION <- switch(REGLA_FUSION,
  VB = "Límite DIFERENTE si dif > Umbral_Pct (solo VB); la prueba de equivalencia (IC90 de la diferencia dentro de ±umbral) es informativa",
  EQUIVALENCIA = "Límite EQUIVALENTE solo si el IC90 de la diferencia queda dentro de ±Umbral_Pct (TOST, alfa 0,05); DIFERENTE si dif > Umbral_Pct; NO CONCLUYENTE en otro caso (no se fusiona)",
  VB_O_SOLAPAMIENTO = "Regla v8: límite DIFERENTE si dif > Umbral_Pct y IC90 sin solapamiento (no recomendada)")

if (FORZAR_FUTURE_SECUENCIAL) {
  if (requireNamespace("future", quietly = TRUE)) {
    future::plan(future::sequential)
    options(future.rng.onMisuse = "ignore")
  } else {
    warning("FORZAR_FUTURE_SECUENCIAL = TRUE, pero el paquete 'future' no está disponible.")
  }
}

# =====================================================
# 1. FUNCIONES AUXILIARES
# =====================================================
limpiar_texto <- function(x) toupper(trimws(as.character(x)))

# Evita que códigos importados como numéricos queden como "12345.0".
limpiar_codigo <- function(x) {
  y <- limpiar_texto(x)
  y <- gsub(",", ".", y)
  y <- gsub("\\.0+$", "", y)
  y
}

num_seguro <- function(x) suppressWarnings(as.numeric(gsub(",", ".", trimws(as.character(x)))))

parse_resultados <- function(x_char, seed = 1234) {
  txt <- trimws(as.character(x_char))
  txt <- gsub(",", ".", txt)

  pat_lt <- "^\\s*[<≤]\\s*([0-9]+(?:\\.[0-9]+)?)\\s*$"
  pat_gt <- "^\\s*[>≥]\\s*([0-9]+(?:\\.[0-9]+)?)\\s*$"

  idx_lt <- grepl(pat_lt, txt)
  idx_gt <- grepl(pat_gt, txt)

  num <- suppressWarnings(as.numeric(txt))

  if (any(idx_lt)) {
    lt_num <- suppressWarnings(as.numeric(sub(pat_lt, "\\1", txt[idx_lt])))
    set.seed(seed)
    num[idx_lt] <- runif(length(lt_num), min = 0, max = lt_num)
  }
  if (any(idx_gt)) {
    num[idx_gt] <- suppressWarnings(as.numeric(sub(pat_gt, "\\1", txt[idx_gt])))
  }
  list(values = num, is_lt = idx_lt, is_gt = idx_gt)
}

# Sexo del plan normalizado a "M", "F" o "M+F" (ambos sexos).
normalizar_sexo_plan <- function(x) {
  s <- limpiar_texto(x)
  out <- s
  out[s %in% c("M", "MASCULINO", "H", "HOMBRE", "VARON", "VARÓN")] <- "M"
  out[s %in% c("F", "FEMENINO", "MUJER")] <- "F"
  out[is.na(s) | s %in% c("", "A", "AMBOS", "AMBOS SEXOS", "T", "TODOS", "X", "I", "M+F")] <- "M+F"
  raros <- unique(out[!(out %in% c("M", "F", "M+F"))])
  if (length(raros) > 0) {
    warning("Valores de sexo no reconocidos en el plan: ", paste(raros, collapse = ", "),
            ". Esas filas no casarán con ningún dato.")
  }
  out
}

sexos_de_etiqueta <- function(lab) if (identical(lab, "M+F")) c("M", "F") else lab

formato_edad <- function(anios) {
  if (is.na(anios) || anios == 0) return("0")
  dias <- anios * 365.25
  if (dias < 1)  return(paste0(round(dias * 24, 0), "h"))
  if (dias < 90) return(paste0(round(dias, 0), "d"))
  if (anios < 2) return(paste0(round(anios * 12, 0), "m"))
  paste0(round(anios, 0), "a")
}
formato_rango_edad <- function(edad_min, edad_max) paste0(formato_edad(edad_min), " - ", formato_edad(edad_max))

criterio_ic90_quinto <- function(anchura_ic90, rango_ri_estimado) {
  if (!is.finite(anchura_ic90) || !is.finite(rango_ri_estimado) || rango_ri_estimado <= 0) {
    return("NO APLICA")
  }
  ifelse(anchura_ic90 < (0.2 * rango_ri_estimado), "SÍ", "NO")
}

obtener_codigos_prueba <- function(df) {
  if (nrow(df) == 0 || !(COL_TEST_CODE %in% names(df))) return(NA_character_)
  codigos <- unique(na.omit(df[[COL_TEST_CODE]]))
  codigos <- codigos[nzchar(codigos)]
  if (length(codigos) == 0) return(NA_character_)
  paste(sort(codigos), collapse = "; ")
}

safe_filename <- function(x) {
  x <- limpiar_texto(x)
  x <- gsub("[^A-Z0-9_+-]+", "_", x)
  x <- gsub("\\+", "y", x)
  x <- gsub("_+", "_", x)
  substr(x, 1, 120)
}

# Conserva un resultado por combinación de 'claves' según ESTRATEGIA_PACIENTE.
deduplicar_pacientes <- function(df, claves, seed = SEED_RAND) {
  if (nrow(df) == 0) return(df)
  if (ESTRATEGIA_PACIENTE == "PRIMERO") {
    df <- df[order(is.na(df$Fecha_Extraccion), df$Fecha_Extraccion, df$.Orden_Original), , drop = FALSE]
  } else if (ESTRATEGIA_PACIENTE == "ULTIMO") {
    df <- df[order(is.na(df$Fecha_Extraccion), -as.numeric(df$Fecha_Extraccion), -df$.Orden_Original), , drop = FALSE]
  } else {
    set.seed(seed)
    df <- df[order(runif(nrow(df)), df$.Orden_Original), , drop = FALSE]
  }
  clave <- do.call(paste, c(lapply(claves, function(k) df[[k]]), sep = "\r"))
  df <- df[!duplicated(clave), , drop = FALSE]
  df[order(df$.Orden_Original), , drop = FALSE]
}

filtrar_estrato <- function(df, codigo, sexos, edad_min, edad_max) {
  sel <- !is.na(df[[COL_TEST_CODE]]) & df[[COL_TEST_CODE]] == codigo &
    !is.na(df$Sexo_Norm) & df$Sexo_Norm %in% sexos &
    !is.na(df$Edad) & df$Edad >= edad_min & df$Edad < edad_max
  df[sel, , drop = FALSE]
}

# =====================================================
# 2. CARGA DE DATOS
# =====================================================
# --- Dónde están los datos y dónde van los resultados ---
ruta_datos  <- normalizePath(CARPETA_DATOS, winslash = "/", mustWork = FALSE)
ruta_script <- normalizePath(getwd(), winslash = "/")
if (startsWith(paste0(tolower(ruta_datos), "/"), paste0(tolower(ruta_script), "/"))) {
  stop("CARPETA_DATOS (", ruta_datos, ") está dentro de la carpeta del script. ",
       "Pon los datos en otra carpeta para que no puedan acabar en GitHub.")
}
if (grepl("onedrive|dropbox|google ?drive|icloud|sharepoint", ruta_datos, ignore.case = TRUE)) {
  stop("CARPETA_DATOS (", ruta_datos, ") se sincroniza con la nube. ",
       "Pon los datos en una carpeta local del ordenador del hospital.")
}
if (!file.exists(PLAN_XLS)) {
  stop("No se encuentra '", PLAN_XLS, "'. Abre el proyecto con el archivo .Rproj. La carpeta de trabajo actual es ", getwd(), ".")
}
if (!file.exists(DATA_CSV)) stop("No se encuentra el archivo de datos '", DATA_CSV, "'.")

# --- Lectura ---
# Solo se cargan las columnas del apartado A. El DNI, el médico, los
# diagnósticos y lo demás que traiga el archivo no llegan a entrar en R.
# Si la lectura da algún aviso se para, porque un archivo con otra codificación
# se puede quedar leído a medias sin que se note.
leer_csv <- function(...) tryCatch(
  read.csv(DATA_CSV, sep = csv_sep, fileEncoding = CSV_CODIF, stringsAsFactors = FALSE, check.names = FALSE, ...),
  warning = function(w) stop("El archivo de datos no se ha leído bien (", conditionMessage(w),
                             "). Prueba a cambiar CSV_CODIF.", call. = FALSE))
cuenta <- function(car, x) lengths(regmatches(x, gregexpr(car, x, fixed = TRUE, useBytes = TRUE)))
primera_linea <- readLines(DATA_CSV, n = 1, warn = FALSE)
csv_sep <- if (cuenta(";", primera_linea) > cuenta(",", primera_linea)) ";" else ","
columnas <- trimws(names(leer_csv(nrows = 1, colClasses = "character")))

cols_paciente   <- c(COL_PATIENT_ID, COL_SEX_DATA, COL_FECHA_NAC, COL_FECHA_EXT, COL_CENTRO, COL_GFH, COL_URGENTE)
cols_necesarias <- c(cols_paciente, unlist(EQUIV_PRUEBAS, use.names = FALSE))
cols_faltan <- setdiff(cols_necesarias, columnas)
if (length(cols_faltan) > 0) {
  stop("No se encuentran estas columnas en el archivo de datos: ", paste(cols_faltan, collapse = ", "),
       ".\n  Las primeras columnas que hay son: ", paste(head(columnas, 70), collapse = " | "),
       ".\n  Corrige los nombres en el apartado A. Si son solo las que llevan tilde, cambia CSV_CODIF.")
}
if (anyDuplicated(columnas[columnas %in% cols_necesarias])) stop("Hay columnas repetidas en el archivo de datos.")

datos_pet <- leer_csv(colClasses = ifelse(columnas %in% cols_necesarias, "character", "NULL"))
names(datos_pet) <- trimws(names(datos_pet))
# Los valores vienen con comillas dentro del texto ("14.2")
datos_pet[] <- lapply(datos_pet, function(x) { x <- trimws(gsub('"', "", x, fixed = TRUE)); x[is.na(x)] <- ""; x })
n_leidas <- nrow(datos_pet)
datos_pet <- datos_pet[rowSums(datos_pet != "") > 0, , drop = FALSE]
message(sprintf("[INFO] Peticiones leídas: %d (y %d filas en blanco que se quitan)", nrow(datos_pet), n_leidas - nrow(datos_pet)))
if (nrow(datos_pet) == 0) stop("El archivo de datos no tiene ninguna petición.")

plan_raw  <- readxl::read_excel(PLAN_XLS)
for (col_plan in c(PLAN_CODE, PLAN_DESC, PLAN_SEX, PLAN_TIME_UNIT, PLAN_TIME_VAL, PLAN_VAL_INF, PLAN_VAL_SUP)) {
  if (!(col_plan %in% names(plan_raw))) stop("ERROR: No se encuentra la columna '", col_plan, "' en el Excel de IRB.")
}

plan_raw[[PLAN_CODE]] <- limpiar_codigo(plan_raw[[PLAN_CODE]])
plan_raw[[PLAN_DESC]] <- limpiar_texto(plan_raw[[PLAN_DESC]])
plan_raw$Sexo_Plan    <- normalizar_sexo_plan(plan_raw[[PLAN_SEX]])

# =====================================================
# 3. PRE-PROCESAMIENTO DEL PLAN
# =====================================================
plan_procesado <- plan_raw %>%
  mutate(
    .unidad_upper = toupper(trimws(as.character(.data[[PLAN_TIME_UNIT]]))),
    .tiempo_num   = num_seguro(.data[[PLAN_TIME_VAL]]),
    Tiempo_Anios  = case_when(
      .unidad_upper %in% c("DIA", "DÍA", "DIAS", "DÍAS", "DAY", "DAYS") ~ .tiempo_num / 365.25,
      .unidad_upper %in% c("MES", "MESES", "MONTH", "MONTHS")           ~ .tiempo_num / 12,
      TRUE                                                                ~ .tiempo_num
    )
  ) %>%
  select(-.unidad_upper, -.tiempo_num) %>%
  arrange(.data[[PLAN_CODE]], Sexo_Plan, Tiempo_Anios) %>%
  group_by(.data[[PLAN_CODE]], Sexo_Plan) %>%
  mutate(
    Edad_Min = lag(Tiempo_Anios, default = 0),
    Edad_Max = Tiempo_Anios
  ) %>%
  ungroup()

if (PROBAR_SOLO_UNA_PRUEBA) {
  if (PRUEBA_A_PROBAR_ES_CODIGO) {
    plan_procesado <- plan_procesado %>% filter(.data[[PLAN_CODE]] == limpiar_codigo(PRUEBA_A_PROBAR))
  } else {
    plan_procesado <- plan_procesado %>% filter(.data[[PLAN_DESC]] == limpiar_texto(PRUEBA_A_PROBAR))
  }
  if (nrow(plan_procesado) == 0) {
    stop("ERROR: No se ha encontrado ninguna prueba en el Excel para PRUEBA_A_PROBAR = '",
         PRUEBA_A_PROBAR, "'. Revisa si estás buscando por código o por descripción.")
  }
  message(sprintf("\n[INFO] MODO PRUEBA ACTIVADO. Procesando: %s", PRUEBA_A_PROBAR))
}

# =====================================================
# 4. PRE-PROCESAMIENTO DE DATOS REALES
# =====================================================
# --- Fechas ---
# Con un formato equivocado R no da error, sino que lee "15/03/2026" como el año
# 15 o cambia el día por el mes. Por eso se descartan los años imposibles y el
# formato se elige con todas las fechas del archivo.
limpiar_fecha <- function(x) sub(" .*$", "", gsub("-", "/", x, fixed = TRUE))
a_fecha <- function(txt, formato) {
  f <- as.Date(txt, format = gsub("-", "/", formato, fixed = TRUE))
  anio <- as.integer(format(f, "%Y"))
  f[!is.na(anio) & (anio < 1900 | anio > 2100)] <- NA
  f
}
fechas_ext_txt <- limpiar_fecha(datos_pet[[COL_FECHA_EXT]])
fechas_nac_txt <- limpiar_fecha(datos_pet[[COL_FECHA_NAC]])
fechas_txt <- c(fechas_ext_txt, fechas_nac_txt)
fechas_txt <- fechas_txt[nzchar(fechas_txt)]
formatos_fecha <- if (toupper(FORMATO_FECHA) == "AUTO") c("%d/%m/%Y", "%m/%d/%Y", "%Y/%m/%d") else FORMATO_FECHA
pct_fecha <- sapply(formatos_fecha, function(f) 100 * mean(!is.na(a_fecha(fechas_txt, f))))
formatos_ok <- formatos_fecha[is.finite(pct_fecha) & pct_fecha >= 99]
if (length(formatos_ok) != 1) {
  stop(if (length(formatos_ok) == 0) "Las fechas no se leen bien" else "No se puede saber si las fechas son día/mes o mes/día",
       " (", paste0(formatos_fecha, " lee el ", round(pct_fecha, 1), " %", collapse = ", "),
       ").\n  En el archivo vienen así (cada 9 es una cifra): ",
       paste(head(unique(gsub("[0-9]", "9", fechas_txt)), 4), collapse = ", "),
       ".\n  Pon el formato a mano en FORMATO_FECHA.")
}
message("[INFO] Formato de las fechas: ", formatos_ok)
datos_pet$Fecha_Extraccion <- a_fecha(fechas_ext_txt, formatos_ok)
datos_pet$Edad <- as.numeric(difftime(datos_pet$Fecha_Extraccion, a_fecha(fechas_nac_txt, formatos_ok), units = "days")) / 365.25

# --- Paciente ---
datos_pet$Paciente_ID_Norm <- datos_pet[[COL_PATIENT_ID]]
datos_pet$Paciente_ID_Norm[toupper(datos_pet$Paciente_ID_Norm) %in% c("", "NA", "N/A", "NULL")] <- NA_character_

# --- Sexo ---
raw_sex <- limpiar_texto(datos_pet[[COL_SEX_DATA]])
val_h <- limpiar_texto(VALORES_HOMBRE)
val_m <- limpiar_texto(VALORES_MUJER)
if (length(intersect(val_h, val_m)) > 0) {
  stop("Hay valores que están a la vez en VALORES_HOMBRE y VALORES_MUJER: ", paste(intersect(val_h, val_m), collapse = ", "))
}
datos_pet$Sexo_Norm <- NA_character_
datos_pet$Sexo_Norm[raw_sex %in% val_h] <- "M"   # código interno, M = masculino
datos_pet$Sexo_Norm[raw_sex %in% val_m] <- "F"
if (mean(is.na(datos_pet$Sexo_Norm) & raw_sex != "") > 0.01 || length(unique(na.omit(datos_pet$Sexo_Norm))) < 2) {
  stop("Los valores de la columna ", COL_SEX_DATA, " no cuadran con VALORES_HOMBRE y VALORES_MUJER. En el archivo hay: ",
       paste(names(table(raw_sex)), table(raw_sex), sep = " = ", collapse = ", "), ".\n  Corrígelo en el apartado A.")
}

# --- Filtros ---
# Para si un filtro deja el archivo vacío, y enseña los valores que había.
comprobar_filtro <- function(antes, incluir, columna, parametro) {
  message(sprintf("[INFO] Filtro por %s: quedan %d de %d peticiones", columna, sum(incluir), nrow(antes)))
  if (!any(incluir)) {
    vals <- names(sort(table(antes[[columna]]), decreasing = TRUE))
    stop("El filtro por ", columna, " no deja ninguna petición. Los valores que hay son: ",
         paste(head(vals, 60), collapse = " | "), ".\n  Revisa ", parametro, " en el apartado A.")
  }
  antes[incluir, , drop = FALSE]
}
resumen_valores <- function(columna, incluir) {
  data.frame(Columna = columna, Valor = limpiar_texto(datos_pet[[columna]]), Incluido = ifelse(incluir, "SÍ", "NO")) %>%
    count(Columna, Valor, Incluido, name = "N_Peticiones") %>%
    arrange(desc(Incluido), desc(N_Peticiones))
}

info_urgencia <- "Sin filtro, la exportación no trae la urgencia"
if (USE_URGENTE_FILTER) {
  datos_pet <- comprobar_filtro(datos_pet, limpiar_texto(datos_pet[[COL_URGENTE]]) %in% limpiar_texto(VALORES_URGENTE),
                                COL_URGENTE, "VALORES_URGENTE")
  info_urgencia <- paste(VALORES_URGENTE, collapse = ", ")
} else {
  message("[INFO] No se filtra por urgencia porque no hay COL_URGENTE.")
}

es_primaria <- grepl(PATRON_PRIMARIA, limpiar_texto(datos_pet[[COL_CENTRO]]), perl = TRUE)
centros_servicios_df <- resumen_valores(COL_CENTRO, es_primaria)
datos_pet <- comprobar_filtro(datos_pet, es_primaria, COL_CENTRO, "PATRON_PRIMARIA")
info_ambito <- paste0("Atención Primaria (", COL_CENTRO, " con el patrón '", PATRON_PRIMARIA, "')")

servicio_ok <- !grepl(PATRON_SERVICIOS_EXCLUIR, limpiar_texto(datos_pet[[COL_GFH]]), perl = TRUE)
centros_servicios_df <- bind_rows(centros_servicios_df, resumen_valores(COL_GFH, servicio_ok))
datos_pet <- comprobar_filtro(datos_pet, servicio_ok, COL_GFH, "PATRON_SERVICIOS_EXCLUIR")
info_gfh <- paste0("Servicios excluidos con el patrón '", PATRON_SERVICIOS_EXCLUIR, "'")

cat("\n--- Procedencias y servicios (revisar que está bien lo que entra y lo que no) ---\n")
print(centros_servicios_df, row.names = FALSE)

# --- De una fila por petición a una fila por resultado ---
datos_all <- bind_rows(lapply(names(EQUIV_PRUEBAS), function(cod) {
  d <- datos_pet[c("Paciente_ID_Norm", "Sexo_Norm", "Fecha_Extraccion", "Edad")]
  d[[COL_TEST_CODE]] <- cod
  d[[COL_MAG_CODE]]  <- EQUIV_PRUEBAS[[cod]]
  d[[COL_RESULT]]    <- datos_pet[[EQUIV_PRUEBAS[[cod]]]]
  d[d[[COL_RESULT]] != "", , drop = FALSE]
}))
rownames(datos_all) <- NULL
datos_all$.Orden_Original <- seq_len(nrow(datos_all))
sin_datos <- setdiff(names(EQUIV_PRUEBAS), unique(datos_all[[COL_TEST_CODE]]))
if (length(sin_datos) > 0) {
  warning("Estas pruebas no tienen ningún resultado: ", paste(unlist(EQUIV_PRUEBAS[sin_datos]), collapse = ", "),
          call. = FALSE, immediate. = TRUE)
}

# --- Solo las magnitudes del plan (acelera filtros posteriores) ---
datos_all <- datos_all[datos_all[[COL_TEST_CODE]] %in% unique(plan_procesado[[PLAN_CODE]]), , drop = FALSE]

# --- Clave de paciente: cada fila sin identificador recibe una clave propia ---
id_ausente <- is.na(datos_all$Paciente_ID_Norm)
datos_all$.Paciente_Clave <- datos_all$Paciente_ID_Norm
datos_all$.Paciente_Clave[id_ausente] <- paste0("__SIN_ID_FILA_", datos_all$.Orden_Original[id_ausente])
if (USAR_UN_RESULTADO_POR_PACIENTE && any(id_ausente)) {
  warning(sum(id_ausente), " resultados del dataset filtrado no tienen ", COL_PATIENT_ID,
          ". Se conservarán como observaciones independientes.")
}

# --- Conversión numérica (una sola vez, con semilla fija para los "<X") ---
parsed_global <- parse_resultados(datos_all[[COL_RESULT]], seed = SEED_RAND)
datos_all$.Valor_Num <- parsed_global$values
datos_all$.Es_LT     <- parsed_global$is_lt
datos_all$.Es_GT     <- parsed_global$is_gt

# Resultados utilizables: numéricos, con sexo y edad válidos
datos_validos <- datos_all[is.finite(datos_all$.Valor_Num) &
                             !is.na(datos_all$Sexo_Norm) &
                             !is.na(datos_all$Edad) & datos_all$Edad >= 0, , drop = FALSE]

# --- Un resultado por paciente y magnitud (antes de crear los grupos) ---
if (USAR_UN_RESULTADO_POR_PACIENTE && ALCANCE_DEDUP == "PRUEBA") {
  datos_analisis <- deduplicar_pacientes(datos_validos, c(COL_TEST_CODE, ".Paciente_Clave"), seed = SEED_RAND)
} else {
  datos_analisis <- datos_validos
}

info_dedup <- if (!USAR_UN_RESULTADO_POR_PACIENTE) {
  "Sin deduplicación (todas las determinaciones)"
} else {
  paste0("Un resultado por paciente | alcance: ", ALCANCE_DEDUP, " | estrategia: ", ESTRATEGIA_PACIENTE)
}

# --- Resumen de deduplicación por magnitud ---
resumen_dedup_df <- datos_all %>%
  group_by(Codigo_Prueba = .data[[COL_TEST_CODE]]) %>%
  summarise(Descripcion_Datos = paste(sort(unique(.data[[COL_MAG_CODE]])), collapse = "; "),
            N_Resultados_Total = n(), .groups = "drop") %>%
  left_join(datos_validos %>%
              group_by(Codigo_Prueba = .data[[COL_TEST_CODE]]) %>%
              summarise(N_Validos = n(),
                        N_Pacientes_Unicos = n_distinct(.Paciente_Clave),
                        N_Sin_ID_Paciente = sum(startsWith(.Paciente_Clave, "__SIN_ID_FILA_")),
                        .groups = "drop"),
            by = "Codigo_Prueba") %>%
  left_join(datos_analisis %>%
              group_by(Codigo_Prueba = .data[[COL_TEST_CODE]]) %>%
              summarise(N_Tras_Dedup_Global = n(), .groups = "drop"),
            by = "Codigo_Prueba") %>%
  mutate(across(c(N_Validos, N_Pacientes_Unicos, N_Sin_ID_Paciente, N_Tras_Dedup_Global),
                ~ ifelse(is.na(.x), 0L, .x)),
         N_Repetidos_Excluidos_Global = N_Validos - N_Tras_Dedup_Global,
         Pct_Repetidos = round(100 * N_Repetidos_Excluidos_Global / pmax(N_Validos, 1), 1))

# =====================================================
# 5. FUNCIONES DE ESTRATO (preparación, refineR, comparación, fusión)
# =====================================================
# Un "estrato" es una lista con: id, codigo, desc, sexo_label, sexos, edad_min,
# edad_max, val_inf/val_sup teóricos, tiene_inf/tiene_sup, origen (grupos del
# plan que lo componen), fusiones, y tras calcularlo: estado, ri, fila.

preparar_estrato <- function(est, seed) {
  m_all <- filtrar_estrato(datos_all,      est$codigo, est$sexos, est$edad_min, est$edad_max)
  m_val <- filtrar_estrato(datos_validos,  est$codigo, est$sexos, est$edad_min, est$edad_max)
  m_ana <- filtrar_estrato(datos_analisis, est$codigo, est$sexos, est$edad_min, est$edad_max)

  if (USAR_UN_RESULTADO_POR_PACIENTE && ALCANCE_DEDUP == "GRUPO") {
    m_use <- deduplicar_pacientes(m_ana, ".Paciente_Clave", seed = seed)
  } else {
    m_use <- m_ana
  }

  n_pac <- if (nrow(m_val) > 0) n_distinct(m_val$.Paciente_Clave) else 0L
  list(
    data = m_use,
    data_validos = m_val,
    values = m_use$.Valor_Num,
    codigos_obs = obtener_codigos_prueba(m_all),
    N_resultados_grupo = nrow(m_all),
    N_validos_antes_dedup = nrow(m_val),
    N_pacientes_unicos = n_pac,
    N_repetidos_excluidos = nrow(m_val) - nrow(m_use),
    # En alcance "PRUEBA": pacientes con resultados en este grupo cuyo resultado
    # seleccionado cayó en otro grupo de sexo/edad de la misma magnitud.
    N_pacientes_otro_grupo = n_pac - nrow(m_use),
    N_id_paciente_ausente = sum(startsWith(m_val$.Paciente_Clave, "__SIN_ID_FILA_")),
    N_final = nrow(m_use),
    LT_count = sum(m_use$.Es_LT, na.rm = TRUE),
    GT_count = sum(m_use$.Es_GT, na.rm = TRUE)
  )
}

determinar_tipo_ri <- function(tiene_inf, tiene_sup) {
  if (tiene_inf && tiene_sup)  return(list(perc = c(0.025, 0.975), tipo = "Intervalo Completo"))
  if (!tiene_inf && tiene_sup) return(list(perc = 0.95, tipo = "Limite Superior"))
  if (tiene_inf && !tiene_sup) return(list(perc = 0.05, tipo = "Limite Inferior"))
  list(perc = c(0.025, 0.975), tipo = "Desconocido (Asume Intervalo)")
}

contador_refiner <- 0L
ajustar_refiner <- function(vals, seed) {
  tryCatch({
    if (FORZAR_FUTURE_SECUENCIAL && requireNamespace("future", quietly = TRUE)) {
      future::plan(future::sequential)
    }
    set.seed(seed)
    findRI(Data = vals, model = MODELO_REFINER, NBootstrap = NBOOTSTRAP)
  }, error = function(e) {
    attr_err <- structure(list(), class = "error_refiner")
    attr(attr_err, "mensaje") <- conditionMessage(e)
    attr_err
  }, finally = {
    contador_refiner <<- contador_refiner + 1L
    if (LIMPIAR_MEMORIA_CADA > 0 && contador_refiner %% LIMPIAR_MEMORIA_CADA == 0) gc()
    if (PAUSA_ENTRE_REFINER > 0) Sys.sleep(PAUSA_ENTRE_REFINER)
  })
}

extraer_fraccion_np <- function(mod) {
  np_frac <- NA
  if ("P" %in% names(mod)) np_frac <- mod$P
  else if ("NPfraction" %in% names(mod)) np_frac <- mod$NPfraction
  else if (!is.null(mod$model) && "P" %in% names(mod$model)) np_frac <- mod$model$P
  else {
    out_txt <- capture.output(print(mod))
    linea_np <- grep("NP fraction", out_txt, value = TRUE)
    if (length(linea_np) > 0) {
      np_frac <- suppressWarnings(as.numeric(gsub("[^0-9.]", "", sub(".*:", "", linea_np[1]))))
    }
  }
  suppressWarnings(as.numeric(np_frac[1]))
}

fmt_ic <- function(lo, hi) if (is.finite(lo) && is.finite(hi)) paste0("[", round(lo, 2), " - ", round(hi, 2), "]") else NA_character_

construir_fila <- function(est, prep, ri) {
  r <- if (is.null(ri)) list() else ri
  g <- function(nm, def = NA) if (!is.null(r[[nm]])) r[[nm]] else def
  data.frame(
    ID_Estrato                = est$id,
    Tipo_Estrato              = est$tipo_estrato,
    Grupos_Origen             = paste(est$origen, collapse = " ; "),
    Codigo_Prueba             = est$codigo,
    Codigos_Observados_Datos  = prep$codigos_obs,
    Prueba                    = est$desc,
    Sexo                      = est$sexo_label,
    Rango_Edad                = formato_rango_edad(est$edad_min, est$edad_max),
    Edad_Min_Anios            = round(est$edad_min, 4),
    Edad_Max_Anios            = round(est$edad_max, 4),
    Estado                    = est$estado,
    N_Resultados_Grupo        = prep$N_resultados_grupo,
    N_Validos_Antes_Dedup     = prep$N_validos_antes_dedup,
    N_Pacientes_Unicos        = prep$N_pacientes_unicos,
    N_Repetidos_Excluidos     = prep$N_repetidos_excluidos,
    N_Pacientes_Asignados_Otro_Grupo = prep$N_pacientes_otro_grupo,
    N_ID_Paciente_Ausente     = prep$N_id_paciente_ausente,
    N_Muestras                = prep$N_final,
    Tipo_Calculo              = g("tipo_ri", NA_character_),
    Modelo_RefineR            = MODELO_REFINER,
    Teorico_Inf               = est$val_inf,
    Teorico_Inf_Origen        = est$teorico_inf_txt,
    Percentil_Inf             = g("perc_inf_str", NA_character_),
    Calculado_Inf             = round(g("calc_inf", NA_real_), 2),
    IC90_Inf                  = fmt_ic(g("ic_inf_bajo", NA_real_), g("ic_inf_alto", NA_real_)),
    Teorico_Inf_en_IC         = g("teorico_en_ic_inf", NA_character_),
    Teorico_Sup               = est$val_sup,
    Teorico_Sup_Origen        = est$teorico_sup_txt,
    Percentil_Sup             = g("perc_sup_str", NA_character_),
    Calculado_Sup             = round(g("calc_sup", NA_real_), 2),
    IC90_Sup                  = fmt_ic(g("ic_sup_bajo", NA_real_), g("ic_sup_alto", NA_real_)),
    Teorico_Sup_en_IC         = g("teorico_en_ic_sup", NA_character_),
    Rango_RI_Estimado         = round(g("rango_ri_estimado", NA_real_), 4),
    Anchura_IC90_Inf          = round(g("anchura_ic90_inf", NA_real_), 4),
    Anchura_IC90_Sup          = round(g("anchura_ic90_sup", NA_real_), 4),
    IC90_Inf_menor_1_quinto_RI_Estimado    = g("ic90_inf_quinto", NA_character_),
    IC90_Sup_menor_1_quinto_RI_Estimado    = g("ic90_sup_quinto", NA_character_),
    IC90_global_menor_1_quinto_RI_Estimado = g("ic90_global_quinto", NA_character_),
    Fraccion_Patologica_RefineR = g("fraccion_patol", NA_real_),
    Porcentaje_Fuera_RI_Teorico = g("perc_fuera_teorico", NA_real_),
    Porcentaje_Fuera_Nuevo_RI   = g("perc_fuera_empirico", NA_real_),
    Filtro_Centro             = info_ambito,
    Filtro_Urgencia           = info_urgencia,
    Filtro_GFH                = info_gfh,
    Deduplicacion             = info_dedup,
    Menor_Que_Linealidad      = prep$LT_count,
    Mayor_Que_Linealidad      = prep$GT_count,
    Error_RefineR             = if (is.null(est$error)) NA_character_ else est$error,
    stringsAsFactors = FALSE
  )
}

# Ejecuta refineR sobre un estrato y devuelve el estrato con $estado, $ri y $fila.
calcular_estrato <- function(est, seed) {
  prep <- preparar_estrato(est, seed)
  est$N <- prep$N_final
  est$ri <- NULL
  est$error <- NULL

  if (prep$N_final < MIN_N) {
    est$estado <- "N_INSUFICIENTE"
    est$fila <- construir_fila(est, prep, NULL)
    return(est)
  }

  tri <- determinar_tipo_ri(est$tiene_inf, est$tiene_sup)
  mod <- ajustar_refiner(prep$values, seed)
  res_ri <- NULL
  if (!inherits(mod, "error_refiner")) {
    res_ri <- tryCatch(getRI(mod, RIperc = tri$perc, CIprop = 0.90, pointEst = "medianBS"),
                       error = function(e) { est$error <<- conditionMessage(e); NULL })
  } else {
    est$error <- attr(mod, "mensaje")
  }
  if (is.null(res_ri)) {
    est$estado <- "ERROR_REFINER"
    est$fila <- construir_fila(est, prep, NULL)
    return(est)
  }

  vals <- prep$values
  N_final <- prep$N_final
  np_frac <- extraer_fraccion_np(mod)
  fraccion_patol <- if (is.finite(np_frac)) round((1 - np_frac) * 100, 2) else NA_real_

  ri <- list(tipo_ri = tri$tipo, fraccion_patol = fraccion_patol,
             calc_inf = NA_real_, calc_sup = NA_real_,
             ic_inf_bajo = NA_real_, ic_inf_alto = NA_real_,
             ic_sup_bajo = NA_real_, ic_sup_alto = NA_real_,
             perc_inf_str = NA_character_, perc_sup_str = NA_character_)

  if (length(tri$perc) == 2) {
    ri$calc_inf <- res_ri$PointEst[1]; ri$ic_inf_bajo <- res_ri$CILow[1]; ri$ic_inf_alto <- res_ri$CIHigh[1]
    ri$calc_sup <- res_ri$PointEst[2]; ri$ic_sup_bajo <- res_ri$CILow[2]; ri$ic_sup_alto <- res_ri$CIHigh[2]
    ri$perc_inf_str <- "p2.5"; ri$perc_sup_str <- "p97.5"
  } else if (tri$tipo == "Limite Superior") {
    ri$calc_sup <- res_ri$PointEst[1]; ri$ic_sup_bajo <- res_ri$CILow[1]; ri$ic_sup_alto <- res_ri$CIHigh[1]
    ri$perc_sup_str <- "p95"
  } else {
    ri$calc_inf <- res_ri$PointEst[1]; ri$ic_inf_bajo <- res_ri$CILow[1]; ri$ic_inf_alto <- res_ri$CIHigh[1]
    ri$perc_inf_str <- "p5"
  }

  # % fuera del nuevo intervalo
  n_fuera <- 0
  if (is.finite(ri$calc_inf)) n_fuera <- n_fuera + sum(vals < ri$calc_inf, na.rm = TRUE)
  if (is.finite(ri$calc_sup)) n_fuera <- n_fuera + sum(vals > ri$calc_sup, na.rm = TRUE)
  ri$perc_fuera_empirico <- round(100 * n_fuera / N_final, 2)

  # Teórico dentro del IC90 y % fuera del intervalo teórico (solo si el valor
  # teórico es único; en estratos fusionados con teóricos distintos queda NA)
  if (is.finite(ri$calc_inf)) {
    ri$teorico_en_ic_inf <- if (!is.finite(est$val_inf)) NA_character_ else
      ifelse(est$val_inf >= ri$ic_inf_bajo && est$val_inf <= ri$ic_inf_alto, "SÍ", "NO")
  }
  if (is.finite(ri$calc_sup)) {
    ri$teorico_en_ic_sup <- if (!is.finite(est$val_sup)) NA_character_ else
      ifelse(est$val_sup >= ri$ic_sup_bajo && est$val_sup <= ri$ic_sup_alto, "SÍ", "NO")
  }
  teorico_ok <- (!est$tiene_inf || is.finite(est$val_inf)) && (!est$tiene_sup || is.finite(est$val_sup))
  if (teorico_ok) {
    n_fuera_t <- 0
    if (est$tiene_inf) n_fuera_t <- n_fuera_t + sum(vals < est$val_inf, na.rm = TRUE)
    if (est$tiene_sup) n_fuera_t <- n_fuera_t + sum(vals > est$val_sup, na.rm = TRUE)
    ri$perc_fuera_teorico <- round(100 * n_fuera_t / N_final, 2)
  } else {
    ri$perc_fuera_teorico <- NA_real_
  }

  # Precisión: anchura IC90 frente a 1/5 del rango del RI estimado
  ri$rango_ri_estimado <- if (is.finite(ri$calc_inf) && is.finite(ri$calc_sup)) ri$calc_sup - ri$calc_inf else NA_real_
  ri$anchura_ic90_inf <- if (is.finite(ri$ic_inf_bajo) && is.finite(ri$ic_inf_alto)) ri$ic_inf_alto - ri$ic_inf_bajo else NA_real_
  ri$anchura_ic90_sup <- if (is.finite(ri$ic_sup_bajo) && is.finite(ri$ic_sup_alto)) ri$ic_sup_alto - ri$ic_sup_bajo else NA_real_
  ri$ic90_inf_quinto <- criterio_ic90_quinto(ri$anchura_ic90_inf, ri$rango_ri_estimado)
  ri$ic90_sup_quinto <- criterio_ic90_quinto(ri$anchura_ic90_sup, ri$rango_ri_estimado)
  crit <- c(ri$ic90_inf_quinto, ri$ic90_sup_quinto)
  crit <- crit[crit %in% c("SÍ", "NO")]
  ri$ic90_global_quinto <- if (!is.finite(ri$rango_ri_estimado) || length(crit) == 0) "NO APLICA" else
    if (all(crit == "SÍ")) "SÍ" else "NO"

  est$estado <- "OK"
  est$ri <- ri
  est$fila <- construir_fila(est, prep, ri)
  est
}

crear_estrato_plan <- function(fp, i) {
  val_inf <- num_seguro(fp[[PLAN_VAL_INF]])
  val_sup <- num_seguro(fp[[PLAN_VAL_SUP]])
  rango <- formato_rango_edad(fp$Edad_Min, fp$Edad_Max)
  list(
    id = sprintf("P%03d", i),
    codigo = fp[[PLAN_CODE]],
    desc = fp[[PLAN_DESC]],
    sexo_label = fp$Sexo_Plan,
    sexos = sexos_de_etiqueta(fp$Sexo_Plan),
    edad_min = fp$Edad_Min,
    edad_max = fp$Edad_Max,
    val_inf = val_inf,
    val_sup = val_sup,
    tiene_inf = is.finite(val_inf) && val_inf > 0,
    tiene_sup = is.finite(val_sup) && val_sup > 0,
    teorico_inf_txt = ifelse(is.finite(val_inf), as.character(val_inf), "-"),
    teorico_sup_txt = ifelse(is.finite(val_sup), as.character(val_sup), "-"),
    origen = paste0(fp$Sexo_Plan, " ", rango),
    fusiones = character(0),
    tipo_estrato = "Primario",
    estado = "PENDIENTE"
  )
}

contador_fusion <- 0L
fusionar_estratos <- function(ests, tipo_fusion) {
  contador_fusion <<- contador_fusion + 1L
  sexos <- intersect(c("M", "F"), unique(unlist(lapply(ests, `[[`, "sexos"))))
  unico <- function(v) { v <- unique(v[is.finite(v)]); if (length(v) == 1) v else NA_real_ }
  fus <- unique(c(unlist(lapply(ests, `[[`, "fusiones")), tipo_fusion))
  list(
    id = sprintf("F%03d", contador_fusion),
    codigo = ests[[1]]$codigo,
    desc = ests[[1]]$desc,
    sexo_label = paste(sexos, collapse = "+"),
    sexos = sexos,
    edad_min = min(sapply(ests, `[[`, "edad_min")),
    edad_max = max(sapply(ests, `[[`, "edad_max")),
    val_inf = unico(sapply(ests, `[[`, "val_inf")),
    val_sup = unico(sapply(ests, `[[`, "val_sup")),
    tiene_inf = any(sapply(ests, `[[`, "tiene_inf")),
    tiene_sup = any(sapply(ests, `[[`, "tiene_sup")),
    teorico_inf_txt = paste(unique(unlist(strsplit(sapply(ests, `[[`, "teorico_inf_txt"), " \\| "))), collapse = " | "),
    teorico_sup_txt = paste(unique(unlist(strsplit(sapply(ests, `[[`, "teorico_sup_txt"), " \\| "))), collapse = " | "),
    origen = unique(unlist(lapply(ests, `[[`, "origen"))),
    fusiones = fus,
    tipo_estrato = paste0("Fusionado (", paste(fus, collapse = " + "), ")"),
    estado = "PENDIENTE"
  )
}

dif_relativa <- function(x, y) {
  if (!is.finite(x) || !is.finite(y)) return(NA_real_)
  m <- (x + y) / 2
  if (m <= 0) return(NA_real_)
  100 * abs(x - y) / m
}
solapan_ic <- function(lo1, hi1, lo2, hi2) {
  if (!all(is.finite(c(lo1, hi1, lo2, hi2)))) return(NA_character_)
  ifelse(lo1 <= hi2 && lo2 <= hi1, "SÍ", "NO")
}

# IC90 de la diferencia relativa (A - B) en % de la media, método MOVER
# (Zou & Donner, 2008) a partir de los IC90 de cada grupo, asumiendo grupos
# independientes. Devuelve c(inferior, superior) con signo.
ic_dif_relativa <- function(A, a_lo, a_hi, B, b_lo, b_hi) {
  if (!all(is.finite(c(A, a_lo, a_hi, B, b_lo, b_hi)))) return(c(NA_real_, NA_real_))
  m <- (A + B) / 2
  if (m <= 0) return(c(NA_real_, NA_real_))
  d  <- A - B
  lo <- d - sqrt(max(A - a_lo, 0)^2 + max(b_hi - B, 0)^2)
  hi <- d + sqrt(max(a_hi - A, 0)^2 + max(B - b_lo, 0)^2)
  100 * c(lo, hi) / m
}

# Prueba de equivalencia (TOST, alfa = 0,05) con el IC90 de la diferencia:
#   "EQUIVALENTE" -> IC90 entero dentro de ±umbral
#   "DIFERENTE"   -> IC90 entero fuera de ±umbral (diferencia relevante demostrada)
#   "NO CONCLUYENTE" -> el IC90 cruza el umbral
prueba_equivalencia <- function(ic, umbral) {
  if (!all(is.finite(c(ic, umbral)))) return(NA_character_)
  if (ic[1] >= -umbral && ic[2] <= umbral) return("EQUIVALENTE")
  if (ic[1] > umbral || ic[2] < -umbral) return("DIFERENTE")
  "NO CONCLUYENTE"
}

describir_estrato <- function(e) {
  lim <- if (is.null(e$ri)) "sin IRB" else
    paste0("[", round(e$ri$calc_inf, 2), " - ", round(e$ri$calc_sup, 2), "]")
  paste0(e$id, " | ", e$sexo_label, " ", formato_rango_edad(e$edad_min, e$edad_max),
         " | N=", ifelse(is.null(e$N), NA, e$N), " | ", lim)
}

# Compara dos estratos ya calculados frente al umbral VB de la magnitud.
comparar_estratos <- function(a, b, umb, fase) {
  ambos <- !is.null(a$ri) && !is.null(b$ri)
  dif_inf <- if (ambos) dif_relativa(a$ri$calc_inf, b$ri$calc_inf) else NA_real_
  dif_sup <- if (ambos) dif_relativa(a$ri$calc_sup, b$ri$calc_sup) else NA_real_
  solapa_inf <- if (ambos) solapan_ic(a$ri$ic_inf_bajo, a$ri$ic_inf_alto, b$ri$ic_inf_bajo, b$ri$ic_inf_alto) else NA_character_
  solapa_sup <- if (ambos) solapan_ic(a$ri$ic_sup_bajo, a$ri$ic_sup_alto, b$ri$ic_sup_bajo, b$ri$ic_sup_alto) else NA_character_
  ic_inf <- if (ambos) ic_dif_relativa(a$ri$calc_inf, a$ri$ic_inf_bajo, a$ri$ic_inf_alto,
                                       b$ri$calc_inf, b$ri$ic_inf_bajo, b$ri$ic_inf_alto) else c(NA_real_, NA_real_)
  ic_sup <- if (ambos) ic_dif_relativa(a$ri$calc_sup, a$ri$ic_sup_bajo, a$ri$ic_sup_alto,
                                       b$ri$calc_sup, b$ri$ic_sup_bajo, b$ri$ic_sup_alto) else c(NA_real_, NA_real_)
  eq_inf <- prueba_equivalencia(ic_inf, umb$umbral)
  eq_sup <- prueba_equivalencia(ic_sup, umb$umbral)

  # Veredicto por límite según REGLA_FUSION:
  #   "EQUIVALENTE" | "DIFERENTE" | "NO CONCLUYENTE" | NA (límite no comparable)
  veredicto_limite <- function(dif, solapa, eq) {
    if (!is.finite(dif) || !is.finite(umb$umbral)) return(NA_character_)
    supera <- dif > umb$umbral
    if (REGLA_FUSION == "VB") {
      return(if (supera) "DIFERENTE" else "EQUIVALENTE")
    }
    if (REGLA_FUSION == "EQUIVALENCIA") {
      if (supera) return("DIFERENTE")
      if (!is.na(eq) && eq == "EQUIVALENTE") return("EQUIVALENTE")
      return("NO CONCLUYENTE")
    }
    # VB_O_SOLAPAMIENTO (regla v8)
    if (!is.na(solapa)) supera <- supera && solapa == "NO"
    if (supera) "DIFERENTE" else "EQUIVALENTE"
  }
  v_inf <- veredicto_limite(dif_inf, solapa_inf, eq_inf)
  v_sup <- veredicto_limite(dif_sup, solapa_sup, eq_sup)
  veredictos <- c(v_inf, v_sup)
  evaluables <- !is.na(veredictos)

  # Se fusiona solo si TODOS los límites comparables son EQUIVALENTES.
  if (!is.finite(umb$umbral)) {
    fusionar <- FALSE; decision <- "NO FUSIONAR (sin umbral VB)"
  } else if (!any(evaluables)) {
    fusionar <- FALSE; decision <- "NO FUSIONAR (sin límites comparables)"
  } else {
    fusionar <- all(veredictos[evaluables] == "EQUIVALENTE")
    nombres <- c("inferior", "superior")
    lims_dif <- nombres[evaluables & veredictos == "DIFERENTE"]
    lims_nc  <- nombres[evaluables & veredictos == "NO CONCLUYENTE"]
    decision <- if (fusionar) "FUSIONAR" else if (length(lims_dif) > 0) {
      paste0("MANTENER SEPARADOS (difiere límite ", paste(lims_dif, collapse = " y "), ")")
    } else {
      paste0("NO FUSIONAR (equivalencia no demostrada en límite ", paste(lims_nc, collapse = " y "), ")")
    }
  }

  fila <- data.frame(
    Codigo_Prueba   = a$codigo,
    Prueba          = a$desc,
    Fase            = fase,
    Estrato_A       = describir_estrato(a),
    Estrato_B       = describir_estrato(b),
    Criterio        = CRITERIO_PARTICION,
    Regla_Fusion    = REGLA_FUSION,
    CVI             = umb$cvi,
    CVG             = umb$cvg,
    Umbral_Pct      = round(umb$umbral, 2),
    Inf_A           = if (is.null(a$ri)) NA_real_ else round(a$ri$calc_inf, 3),
    Inf_B           = if (is.null(b$ri)) NA_real_ else round(b$ri$calc_inf, 3),
    Dif_Inf_Pct     = round(dif_inf, 2),
    IC90_Dif_Inf_Pct = fmt_ic(ic_inf[1], ic_inf[2]),
    Equivalencia_Inf = eq_inf,
    IC90_Inf_Solapan = solapa_inf,
    Veredicto_Inf   = v_inf,
    Sup_A           = if (is.null(a$ri)) NA_real_ else round(a$ri$calc_sup, 3),
    Sup_B           = if (is.null(b$ri)) NA_real_ else round(b$ri$calc_sup, 3),
    Dif_Sup_Pct     = round(dif_sup, 2),
    IC90_Dif_Sup_Pct = fmt_ic(ic_sup[1], ic_sup[2]),
    Equivalencia_Sup = eq_sup,
    IC90_Sup_Solapan = solapa_sup,
    Veredicto_Sup   = v_sup,
    Decision        = decision,
    Resultado_Fusion = NA_character_,
    Nota_VB         = umb$nota,
    stringsAsFactors = FALSE
  )
  list(fusionar = fusionar, fila = fila)
}

fila_evaluacion_simple <- function(a, b, fase, decision, umb) {
  data.frame(Codigo_Prueba = a$codigo, Prueba = a$desc, Fase = fase,
             Estrato_A = describir_estrato(a), Estrato_B = describir_estrato(b),
             Criterio = CRITERIO_PARTICION, Regla_Fusion = REGLA_FUSION,
             CVI = umb$cvi, CVG = umb$cvg,
             Umbral_Pct = round(umb$umbral, 2), Decision = decision,
             Resultado_Fusion = NA_character_, Nota_VB = umb$nota, stringsAsFactors = FALSE)
}

# =====================================================
# 6. TABLA DE VARIACIÓN BIOLÓGICA
# =====================================================
leer_tabla_bv <- function(ruta) {
  ext <- tolower(tools::file_ext(ruta))
  if (ext %in% c("xlsx", "xls")) {
    tb <- as.data.frame(readxl::read_excel(ruta, sheet = BV_HOJA))
  } else {
    cab <- readLines(ruta, n = 1, encoding = "UTF-8")
    tb <- if (grepl(";", cab)) read.csv2(ruta, fileEncoding = "UTF-8", stringsAsFactors = FALSE)
          else read.csv(ruta, fileEncoding = "UTF-8", stringsAsFactors = FALSE)
  }
  if (!(BV_CODE %in% names(tb))) stop("La tabla VB no contiene la columna '", BV_CODE, "'.")
  out <- data.frame(Codigo = limpiar_codigo(tb[[BV_CODE]]), stringsAsFactors = FALSE)
  out$CVI    <- if (BV_CVI %in% names(tb)) num_seguro(tb[[BV_CVI]]) else NA_real_
  out$CVG    <- if (BV_CVG %in% names(tb)) num_seguro(tb[[BV_CVG]]) else NA_real_
  out$Umbral <- if (BV_UMBRAL %in% names(tb)) num_seguro(tb[[BV_UMBRAL]]) else NA_real_
  out$Fuente <- if (BV_FUENTE %in% names(tb)) as.character(tb[[BV_FUENTE]]) else NA_character_
  dups <- unique(out$Codigo[duplicated(out$Codigo)])
  if (length(dups) > 0) warning("Códigos duplicados en la tabla VB (se usa la primera fila): ", paste(dups, collapse = ", "))
  out[!duplicated(out$Codigo), , drop = FALSE]
}

obtener_umbral_bv <- function(codigo) {
  vacio <- list(umbral = NA_real_, cvi = NA_real_, cvg = NA_real_, fuente = NA_character_)
  if (is.null(tabla_bv)) return(c(vacio, nota = "Tabla VB no cargada"))
  f <- tabla_bv[tabla_bv$Codigo == codigo, , drop = FALSE]
  if (nrow(f) == 0) return(c(vacio, nota = "Magnitud no encontrada en la tabla VB"))
  cvi <- f$CVI[1]; cvg <- f$CVG[1]
  umbral <- switch(CRITERIO_PARTICION,
    SESGO_BV = if (is.finite(cvi) && is.finite(cvg)) unname(K_SESGO) * sqrt(cvi^2 + cvg^2) else NA_real_,
    CVG      = if (is.finite(cvg)) FACTOR_CVG * cvg else NA_real_,
    TABLA    = f$Umbral[1])
  nota <- if (is.finite(umbral)) {
    switch(CRITERIO_PARTICION,
      SESGO_BV = sprintf("%.3f x sqrt(CVI^2 + CVG^2) (%s)", K_SESGO, NIVEL_ESPECIFICACION),
      CVG      = sprintf("%.3f x CVG", FACTOR_CVG),
      TABLA    = "Umbral directo de la tabla")
  } else {
    paste0("Faltan datos en la tabla VB para el criterio ", CRITERIO_PARTICION)
  }
  list(umbral = umbral, cvi = cvi, cvg = cvg, fuente = f$Fuente[1], nota = nota)
}

tabla_bv <- NULL
if (EVALUAR_AGRUPACION) {
  if (!file.exists(BV_TABLA)) {
    stop("EVALUAR_AGRUPACION = TRUE, pero no se encuentra la tabla VB: ", BV_TABLA)
  }
  tabla_bv <- leer_tabla_bv(BV_TABLA)
}

# =====================================================
# 7. ESTRATOS PRIMARIOS Y VISTA PREVIA DE N
# =====================================================
estratos_primarios <- lapply(seq_len(nrow(plan_procesado)), function(i) crear_estrato_plan(plan_procesado[i, ], i))

cat("\n========================================================\n")
cat("  VISTA PREVIA: N de resultados válidos por grupo\n")
cat("  Filtro urgencia:", info_urgencia, "\n")
cat("  Filtro ámbito:  ", info_ambito, "\n")
cat("  Exclusión GFH:  ", info_gfh, "\n")
cat("  Deduplicación:  ", info_dedup, "\n")
cat("  Modelo refineR: ", MODELO_REFINER, "\n")
if (EVALUAR_AGRUPACION) {
  cat("  Fase 2 (partición VB):", CRITERIO_PARTICION,
      if (CRITERIO_PARTICION == "SESGO_BV") paste0("(", NIVEL_ESPECIFICACION, ")") else "",
      "| Regla:", REGLA_FUSION,
      "| Sexo:", ifelse(EVALUAR_SEXO, MODO_SEXO, "NO"), "| Edad:", ifelse(EVALUAR_EDAD, "SÍ", "NO"), "\n")
}
cat("========================================================\n\n")

cat("--- Resumen de deduplicación por magnitud ---\n")
print(as.data.frame(resumen_dedup_df), row.names = FALSE)
cat("\n")

preview_list <- list()
desglose_list <- list()
col_desglose <- NA_character_   # sin desglose por centro, para no sacar recuentos muy pequeños

for (i in seq_along(estratos_primarios)) {
  est <- estratos_primarios[[i]]
  prep <- preparar_estrato(est, seed = SEED_RAND + i)
  umb <- if (EVALUAR_AGRUPACION) obtener_umbral_bv(est$codigo) else list(umbral = NA_real_)
  preview_list[[i]] <- data.frame(
    ID_Estrato = est$id,
    Codigo_Prueba = est$codigo,
    Codigos_Observados_Datos = prep$codigos_obs,
    Prueba     = est$desc,
    Sexo       = est$sexo_label,
    Rango_Edad = formato_rango_edad(est$edad_min, est$edad_max),
    N_Resultados_Grupo = prep$N_resultados_grupo,
    N_Validos_Antes_Dedup = prep$N_validos_antes_dedup,
    N_Pacientes_Unicos = prep$N_pacientes_unicos,
    N_Repetidos_Excluidos = prep$N_repetidos_excluidos,
    N_Pacientes_Asignados_Otro_Grupo = prep$N_pacientes_otro_grupo,
    N_ID_Paciente_Ausente = prep$N_id_paciente_ausente,
    N_Usados_RefineR = prep$N_final,
    Cumple_Min = ifelse(prep$N_final >= MIN_N, "SI", "NO"),
    Umbral_VB_Pct = round(umb$umbral, 2),
    stringsAsFactors = FALSE
  )

  if (!is.na(col_desglose) && prep$N_validos_antes_dedup > 0) {
    amb_ok <- function(d) d[!is.na(d[[col_desglose]]) & nzchar(trimws(as.character(d[[col_desglose]]))), , drop = FALSE]
    cv <- amb_ok(prep$data_validos) %>%
      group_by(Ambito = .data[[col_desglose]]) %>%
      summarise(N_Validos_Antes_Dedup = n(), N_Pacientes_Unicos_Validos = n_distinct(.Paciente_Clave), .groups = "drop")
    cu <- amb_ok(prep$data)
    cu <- if (nrow(cu) > 0) cu %>% group_by(Ambito = .data[[col_desglose]]) %>% summarise(N_Usados_RefineR = n(), .groups = "drop") else
      data.frame(Ambito = character(0), N_Usados_RefineR = integer(0))
    conteo <- full_join(cv, cu, by = "Ambito")
    if (nrow(conteo) > 0) {
      conteo[is.na(conteo)] <- 0L
      conteo$N_Repetidos_Excluidos <- conteo$N_Validos_Antes_Dedup - conteo$N_Usados_RefineR
      conteo$ID_Estrato <- est$id
      conteo$Codigo_Prueba <- est$codigo
      conteo$Prueba <- est$desc
      conteo$Sexo <- est$sexo_label
      conteo$Rango_Edad <- formato_rango_edad(est$edad_min, est$edad_max)
      desglose_list[[length(desglose_list) + 1]] <- conteo
    }
  }
}
preview_df <- do.call(rbind, preview_list)
print(preview_df, row.names = FALSE)

cat(sprintf("\n  Grupos totales: %d | Cumplen N >= %d: %d | Sin IRB por N: %d\n",
            nrow(preview_df), MIN_N,
            sum(preview_df$Cumple_Min == "SI"), sum(preview_df$Cumple_Min == "NO")))

desglose_df <- data.frame()
if (length(desglose_list) > 0) {
  desglose_df <- bind_rows(desglose_list) %>%
    select(ID_Estrato, Codigo_Prueba, Prueba, Sexo, Rango_Edad, Ambito,
           N_Validos_Antes_Dedup, N_Pacientes_Unicos_Validos, N_Usados_RefineR, N_Repetidos_Excluidos) %>%
    arrange(ID_Estrato, desc(N_Usados_RefineR))
  cat(sprintf("\n--- Desglose de N por %s para cada grupo ---\n", col_desglose))
  print(as.data.frame(desglose_df), row.names = FALSE)
  cat("\n")
}

if (EVALUAR_AGRUPACION) {
  sin_bv <- unique(preview_df$Codigo_Prueba[!is.finite(preview_df$Umbral_VB_Pct)])
  if (length(sin_bv) > 0) {
    warning("Magnitudes sin umbral VB (no se evaluará su agrupación): ", paste(sin_bv, collapse = ", "))
  }
}

if (SOLO_PREVIEW) {
  message("\n[INFO] SOLO_PREVIEW = TRUE. Revisa las tablas anteriores.")
  message("       Cuando estés listo, cambia SOLO_PREVIEW <- FALSE y vuelve a ejecutar.")
  stop("Vista previa completada. Cambia SOLO_PREVIEW <- FALSE para lanzar refineR.", call. = FALSE)
}

# =====================================================
# 8. FASE 1: CÁLCULO PRIMARIO (grupos del plan)
# =====================================================
total_filas <- length(estratos_primarios)
if (USAR_BARRA_PROGRESO && !DEBUG) {
  cat("\nFASE 1: cálculo de intervalos por grupo del plan...\n")
  pb <- txtProgressBar(min = 0, max = total_filas, style = 3)
}
for (i in seq_len(total_filas)) {
  est <- estratos_primarios[[i]]
  if (DEBUG) message(sprintf("Procesando [%d/%d]: %s (%s) | Sexo: %s | Edad: %.4f-%.4f años",
                             i, total_filas, est$desc, est$codigo, est$sexo_label, est$edad_min, est$edad_max))
  estratos_primarios[[i]] <- calcular_estrato(est, seed = SEED_RAND + i)
  if (DEBUG) message("   Estado: ", estratos_primarios[[i]]$estado)
  if (USAR_BARRA_PROGRESO && !DEBUG) setTxtProgressBar(pb, i)
}
if (USAR_BARRA_PROGRESO && !DEBUG) { close(pb); cat("\n") }

resultados_primarios_df <- bind_rows(lapply(estratos_primarios, `[[`, "fila"))

# =====================================================
# 9. FASE 2: EVALUACIÓN DE PARTICIÓN Y FUSIÓN (criterio VB)
# =====================================================
evaluacion_list <- list()
estratos_finales <- list()
semilla_fusion <- SEED_RAND + 50000L

registrar <- function(fila, resultado = NA_character_) {
  fila$Resultado_Fusion <- resultado
  evaluacion_list[[length(evaluacion_list) + 1]] <<- fila
}

intentar_fusion <- function(ests, tipo) {
  semilla_fusion <<- semilla_fusion + 1L
  calcular_estrato(fusionar_estratos(ests, tipo), seed = semilla_fusion)
}

if (EVALUAR_AGRUPACION) {
  codigos <- unique(sapply(estratos_primarios, `[[`, "codigo"))
  if (USAR_BARRA_PROGRESO && !DEBUG) {
    cat("\nFASE 2: evaluación de partición por sexo y edad...\n")
    pb2 <- txtProgressBar(min = 0, max = length(codigos), style = 3)
  }

  for (ic in seq_along(codigos)) {
    cod <- codigos[ic]
    ests <- Filter(function(e) e$codigo == cod, estratos_primarios)
    umb <- obtener_umbral_bv(cod)

    # ---------- FASE 2a: SEXO (H vs M en tramos de edad idénticos) ----------
    if (EVALUAR_SEXO) {
      clave_tramo <- function(e) sprintf("%.8f|%.8f", e$edad_min, e$edad_max)
      tramos <- unique(sapply(Filter(function(e) e$sexo_label %in% c("M", "F"), ests), clave_tramo))
      pares <- list()
      for (tr in tramos) {
        en_tramo <- Filter(function(e) clave_tramo(e) == tr, ests)
        eM <- Filter(function(e) e$sexo_label == "M", en_tramo)
        eF <- Filter(function(e) e$sexo_label == "F", en_tramo)
        if (length(eM) != 1 || length(eF) != 1) next
        eM <- eM[[1]]; eF <- eF[[1]]
        if (eM$estado == "OK" && eF$estado == "OK") {
          comp <- comparar_estratos(eM, eF, umb, "Sexo")
          pares[[length(pares) + 1]] <- list(m = eM, f = eF, comp = comp, evaluable = TRUE)
        } else {
          fila <- fila_evaluacion_simple(eM, eF, "Sexo", "NO EVALUABLE (algún grupo sin IRB)", umb)
          pares[[length(pares) + 1]] <- list(m = eM, f = eF, comp = list(fusionar = FALSE, fila = fila), evaluable = FALSE)
        }
      }

      if (length(pares) > 0) {
        if (MODO_SEXO == "GLOBAL") {
          todos_ok <- all(sapply(pares, function(p) p$evaluable && p$comp$fusionar))
          for (k in seq_along(pares)) pares[[k]]$comp$fusionar <- todos_ok
        }
        for (p in pares) {
          if (!p$comp$fusionar) {
            nota <- if (MODO_SEXO == "GLOBAL" && p$evaluable && p$comp$fila$Decision == "FUSIONAR")
              "No fusionado: MODO_SEXO = GLOBAL y otro tramo no cumple" else NA_character_
            registrar(p$comp$fila, nota)
            next
          }
          cand <- intentar_fusion(list(p$m, p$f), "Sexo")
          if (cand$estado == "OK") {
            ests <- Filter(function(e) !(e$id %in% c(p$m$id, p$f$id)), ests)
            ests[[length(ests) + 1]] <- cand
            registrar(p$comp$fila, paste0("Fusionado -> ", describir_estrato(cand)))
          } else {
            registrar(p$comp$fila, paste0("Fusión descartada: recálculo ", cand$estado))
          }
        }
      }
    }

    # ---------- FASE 2b: EDAD (tramos contiguos del mismo sexo) ----------
    if (EVALUAR_EDAD) {
      nuevos <- list()
      for (lab in unique(sapply(ests, `[[`, "sexo_label"))) {
        sub <- Filter(function(e) e$sexo_label == lab, ests)
        sub <- sub[order(sapply(sub, `[[`, "edad_min"))]
        bloque <- sub[[1]]
        if (length(sub) > 1) {
          for (k in 2:length(sub)) {
            sig <- sub[[k]]
            contiguo <- abs(bloque$edad_max - sig$edad_min) < 1e-6
            if (!contiguo) {
              nuevos[[length(nuevos) + 1]] <- bloque; bloque <- sig; next
            }
            if (bloque$estado == "OK" && sig$estado == "OK") {
              comp <- comparar_estratos(bloque, sig, umb, paste0("Edad (", lab, ")"))
              if (comp$fusionar) {
                cand <- intentar_fusion(list(bloque, sig), "Edad")
                if (cand$estado == "OK") {
                  registrar(comp$fila, paste0("Fusionado -> ", describir_estrato(cand)))
                  bloque <- cand
                } else {
                  registrar(comp$fila, paste0("Fusión descartada: recálculo ", cand$estado))
                  nuevos[[length(nuevos) + 1]] <- bloque; bloque <- sig
                }
              } else {
                registrar(comp$fila)
                nuevos[[length(nuevos) + 1]] <- bloque; bloque <- sig
              }
            } else if (FUSIONAR_TRAMOS_N_INSUFICIENTE &&
                       (bloque$estado == "N_INSUFICIENTE" || sig$estado == "N_INSUFICIENTE")) {
              cand <- intentar_fusion(list(bloque, sig), "Edad (N insuficiente)")
              registrar(fila_evaluacion_simple(bloque, sig, paste0("Edad (", lab, ")"),
                                               "FUSIONAR (N insuficiente, sin criterio VB)", umb),
                        paste0("Fusionado -> ", describir_estrato(cand), " | Estado: ", cand$estado))
              bloque <- cand
            } else {
              registrar(fila_evaluacion_simple(bloque, sig, paste0("Edad (", lab, ")"),
                                               "NO EVALUABLE (algún tramo sin IRB)", umb))
              nuevos[[length(nuevos) + 1]] <- bloque; bloque <- sig
            }
          }
        }
        nuevos[[length(nuevos) + 1]] <- bloque
      }
      ests <- nuevos
    }

    # Orden de salida: sexo (M, F, M+F) y edad
    ord_sexo <- match(sapply(ests, `[[`, "sexo_label"), c("M", "F", "M+F"))
    ests <- ests[order(ord_sexo, sapply(ests, `[[`, "edad_min"))]
    estratos_finales <- c(estratos_finales, ests)

    if (USAR_BARRA_PROGRESO && !DEBUG) setTxtProgressBar(pb2, ic)
  }
  if (USAR_BARRA_PROGRESO && !DEBUG) { close(pb2); cat("\n") }
} else {
  estratos_finales <- estratos_primarios
}

resultados_finales_df <- bind_rows(lapply(estratos_finales, `[[`, "fila"))
evaluacion_df <- if (length(evaluacion_list) > 0) bind_rows(evaluacion_list) else data.frame()

tabla_bv_usada_df <- data.frame()
if (EVALUAR_AGRUPACION) {
  cods_plan <- unique(sapply(estratos_primarios, `[[`, "codigo"))
  tabla_bv_usada_df <- bind_rows(lapply(cods_plan, function(cod) {
    u <- obtener_umbral_bv(cod)
    data.frame(Codigo_Prueba = cod,
               Prueba = estratos_primarios[[which(sapply(estratos_primarios, `[[`, "codigo") == cod)[1]]]$desc,
               CVI = u$cvi, CVG = u$cvg, Criterio = CRITERIO_PARTICION,
               Umbral_Pct = round(u$umbral, 3), Fuente = u$fuente, Nota = u$nota,
               stringsAsFactors = FALSE)
  }))
}

# Resumen en consola
if (EVALUAR_AGRUPACION) {
  cat("\n--- Estructura final de IRB por magnitud ---\n")
  print(resultados_finales_df %>%
          select(Codigo_Prueba, Prueba, Sexo, Rango_Edad, Tipo_Estrato, Estado, N_Muestras,
                 Calculado_Inf, Calculado_Sup) %>% as.data.frame(), row.names = FALSE)
  if (nrow(evaluacion_df) > 0) {
    cat("\n--- Decisiones de la fase 2 (regla ", REGLA_FUSION, ") ---\n", sep = "")
    print(table(Fase = evaluacion_df$Fase, Decision = sub(" \\(.*", "", evaluacion_df$Decision)))
  }
}

# =====================================================
# 10. EXPORTAR A EXCEL
# =====================================================
if (nrow(resultados_primarios_df) > 0) {
  parametros_df <- data.frame(
    Parametro = c("CENTRO", "Version_refineR", "Version_R", "FORMATO_FECHA", "VALORES_HOMBRE", "VALORES_MUJER",
                  "DATA_CSV", "PLAN_XLS", "MIN_N", "NBOOTSTRAP", "SEED_RAND", "MODELO_REFINER",
                  "Filtro_urgencia", "Filtro_ambito", "Filtro_GFH",
                  "Identificador_paciente", "Un_resultado_por_paciente", "Alcance_dedup", "Estrategia_paciente",
                  "Codigo_prueba_dataset", "Descripcion_dataset", "Codigo_plan_IRB", "Descripcion_plan_IRB", "Clave_enlace_actual",
                  "EVALUAR_AGRUPACION", "BV_TABLA", "CRITERIO_PARTICION", "NIVEL_ESPECIFICACION", "FACTOR_CVG",
                  "Formula_diferencia", "IC90_diferencia", "REGLA_FUSION", "Regla_fusion",
                  "EVALUAR_SEXO", "MODO_SEXO", "EVALUAR_EDAD", "FUSIONAR_TRAMOS_N_INSUFICIENTE",
                  "FORZAR_FUTURE_SECUENCIAL", "PAUSA_ENTRE_REFINER", "LIMPIAR_MEMORIA_CADA"),
    Valor = c(CENTRO_NOMBRE, VERSION_REFINER_USADA, R.version.string, unname(formatos_ok),
              paste(VALORES_HOMBRE, collapse = ", "), paste(VALORES_MUJER, collapse = ", "),
              DATA_CSV, PLAN_XLS, as.character(MIN_N), as.character(NBOOTSTRAP), as.character(SEED_RAND), MODELO_REFINER,
              info_urgencia, info_ambito, info_gfh,
              COL_PATIENT_ID, as.character(USAR_UN_RESULTADO_POR_PACIENTE), ALCANCE_DEDUP, ESTRATEGIA_PACIENTE,
              "Columnas de EQUIV_PRUEBAS", "Columnas de EQUIV_PRUEBAS", PLAN_CODE, PLAN_DESC, "EQUIV_PRUEBAS (columna de la exportación -> CodServolab)",
              as.character(EVALUAR_AGRUPACION), BV_TABLA, CRITERIO_PARTICION, NIVEL_ESPECIFICACION, as.character(FACTOR_CVG),
              "100 * |L_A - L_B| / ((L_A + L_B) / 2)",
              "MOVER (Zou & Donner) a partir de los IC90 de cada grupo; TOST alfa 0,05 frente a ±Umbral_Pct",
              REGLA_FUSION,
              paste0(TEXTO_REGLA_FUSION,
                     "; fusionar solo si todos los límites comparables son EQUIVALENTES; IRB recalculado con datos unificados"),
              as.character(EVALUAR_SEXO), MODO_SEXO, as.character(EVALUAR_EDAD), as.character(FUSIONAR_TRAMOS_N_INSUFICIENTE),
              as.character(FORZAR_FUTURE_SECUENCIAL), as.character(PAUSA_ENTRE_REFINER), as.character(LIMPIAR_MEMORIA_CADA)),
    stringsAsFactors = FALSE
  )
  hojas_salida <- list(Resultados_Primarios = resultados_primarios_df)
  if (EVALUAR_AGRUPACION) {
    hojas_salida$Resultados_Finales    <- resultados_finales_df
    if (nrow(evaluacion_df) > 0) hojas_salida$Evaluacion_Particion <- evaluacion_df
    hojas_salida$Tabla_VB_Usada        <- tabla_bv_usada_df
  }
  hojas_salida$Centros_y_servicios <- centros_servicios_df
  hojas_salida$Resumen_Dedup <- as.data.frame(resumen_dedup_df)
  hojas_salida$Preview_N     <- preview_df
  if (nrow(desglose_df) > 0) hojas_salida$Desglose_Centro <- as.data.frame(desglose_df)
  hojas_salida$Parametros    <- parametros_df

  if (!dir.exists(DIR_SALIDA)) dir.create(DIR_SALIDA, recursive = TRUE)
  write_xlsx(hojas_salida, SALIDA_XLSX_STAMPED)
  message("Proceso finalizado con éxito. Archivo generado: ", SALIDA_XLSX_STAMPED)
} else {
  message("No se generó ningún resultado.")
}

# =====================================================
# 11. APARTADO FINAL OPCIONAL: GRÁFICAS REFINE R
# =====================================================
# Genera las gráficas propias de refineR (plot.RWDRI) para una magnitud,
# sobre los estratos primarios o sobre los finales tras la fase 2.
generar_graficas_refiner <- function() {
  if (!GENERAR_GRAFICAS_REFINER) {
    message("[INFO] GENERAR_GRAFICAS_REFINER = FALSE. No se generan gráficas.")
    return(invisible(NULL))
  }
  if (!dir.exists(DIR_GRAFICAS)) dir.create(DIR_GRAFICAS, recursive = TRUE)

  lista <- if (GRAFICAS_SOBRE == "PRIMARIOS") estratos_primarios else estratos_finales
  if (PRUEBA_GRAFICAS_ES_CODIGO) {
    lista <- Filter(function(e) e$codigo == limpiar_codigo(PRUEBA_GRAFICAS), lista)
  } else {
    lista <- Filter(function(e) e$desc == limpiar_texto(PRUEBA_GRAFICAS), lista)
  }
  if (!is.null(SEXO_GRAFICAS)) {
    lista <- Filter(function(e) e$sexo_label %in% toupper(SEXO_GRAFICAS), lista)
  }
  if (length(lista) == 0) {
    warning("No se han encontrado estratos para PRUEBA_GRAFICAS = ", PRUEBA_GRAFICAS)
    return(invisible(NULL))
  }

  ficheros_generados <- c()
  for (j in seq_along(lista)) {
    est <- lista[[j]]
    seed_j <- SEED_RAND + 10000 + j
    prep <- preparar_estrato(est, seed = seed_j)
    rango <- formato_rango_edad(est$edad_min, est$edad_max)
    if (prep$N_final < MIN_N) {
      message(sprintf("[GRÁFICAS] Omitido %s (%s) | %s | %s: N=%d < MIN_N=%d",
                      est$desc, est$codigo, est$sexo_label, rango, prep$N_final, MIN_N))
      next
    }
    tri <- determinar_tipo_ri(est$tiene_inf, est$tiene_sup)
    mod <- ajustar_refiner(prep$values, seed_j)
    if (inherits(mod, "error_refiner")) {
      warning("Error generando modelo refineR para gráfica: ", est$desc, " | ", attr(mod, "mensaje"))
      next
    }

    nombre_pdf <- paste0(safe_filename(est$codigo), "_", safe_filename(est$desc), "_",
                         safe_filename(est$sexo_label), "_", safe_filename(rango), "_", est$id, ".pdf")
    ruta_pdf <- file.path(DIR_GRAFICAS, nombre_pdf)
    titulo <- paste0(est$desc, " (", est$codigo, ") | Sexo ", est$sexo_label, " | Edad ", rango,
                     " | N=", prep$N_final, " | ", tri$tipo, " | ", est$tipo_estrato)

    pdf(ruta_pdf, width = 10, height = 7)
    tryCatch({
      plot(mod, Scale = "original", RIperc = tri$perc, CIprop = 0.90, pointEst = "medianBS",
           uncertaintyRegion = "bootstrapCI", showPathol = TRUE, showValue = TRUE,
           title = titulo, xlab = est$desc)
    }, error = function(e) {
      plot.new()
      title(main = "No se pudo generar la gráfica refineR")
      text(0.5, 0.5, conditionMessage(e))
    })
    dev.off()
    ficheros_generados <- c(ficheros_generados, ruta_pdf)
  }

  if (length(ficheros_generados) > 0) {
    message("Gráficas refineR generadas en: ", DIR_GRAFICAS)
    message(paste(ficheros_generados, collapse = "\n"))
  } else {
    message("No se generó ninguna gráfica refineR.")
  }
  invisible(ficheros_generados)
}

generar_graficas_refiner()

# =====================================================
# 12. BORRAR LOS DATOS DE PACIENTES DE LA MEMORIA
# =====================================================
# El Excel solo lleva recuentos e intervalos por grupo, ninguna fila de
# paciente. Aquí se borran de la sesión de R los datos leídos, para que no se
# queden en un .RData si alguien guarda el espacio de trabajo al cerrar.
rm(list = intersect(ls(all.names = TRUE), c(
  "datos_pet", "datos_all", "datos_validos", "datos_analisis", "parsed_global", "prep", "raw_sex", "id_ausente",
  "es_primaria", "servicio_ok", "fechas_txt", "fechas_ext_txt", "fechas_nac_txt", ".Last.value")))
invisible(gc())
