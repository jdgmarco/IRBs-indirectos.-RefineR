# Intervalos de referencia del hemograma con refineR

Script de R para calcular los intervalos de referencia biológicos del hemograma con el método indirecto, a partir de los resultados de rutina del laboratorio. Está preparado para la extracción del Hospital de San Juan y se ejecuta allí en local, con los mismos criterios que en La Paz. Los datos no salen del hospital.

## Criterios

**Se incluye**
- Peticiones de Atención Primaria (procedencias que empiezan por "CAP"), también las de las matronas
- Todas las edades y los dos sexos
- Un resultado por paciente y prueba, el primero del periodo

**Se excluye**
- Servicios de Hematología y Oncología
- Peticiones urgentes. La extracción no trae ese dato, así que el script no puede quitarlas. Si ya viene sin urgentes no hay que hacer nada. Si no, se añade esa columna a la extracción y se pone su nombre en `COL_URGENTE`
- Resultados no numéricos y los que no tienen sexo o edad

**Cálculo**
- Mínimo de 400 resultados en cada grupo de sexo y edad
- Percentiles 2,5 y 97,5 con refineR, con su intervalo de confianza del 90 %. Si una prueba solo tiene un límite en las tablas, se calcula el percentil 95 o el 5
- La precisión es buena cuando el intervalo de confianza de cada límite es menor que un quinto de la anchura del intervalo de referencia
- Dos grupos se juntan cuando sus límites no se diferencian más que el sesgo deseable por variación biológica

## Cómo se ejecuta

1. Descarga el repositorio (botón "Code" y "Download ZIP") y descomprímelo en el ordenador.
2. Crea la carpeta `C:/IRB_hemograma_datos` y pon ahí la extracción con el nombre `exportacion_hemograma.csv`. Tiene que ser el CSV tal como sale del sistema, sin abrirlo ni guardarlo con Excel, porque puede cambiar las fechas.
3. Abre `IRB_hemograma.Rproj` con RStudio.
4. La primera vez, instala los paquetes.

   ```r
   install.packages(c("readxl", "writexl", "dplyr", "future", "remotes"))
   remotes::install_version("refineR", version = "2.0.0", upgrade = "never")
   ```

5. Abre `IRB_hemograma_refineR.R`, cambia `SOLO_PREVIEW <- FALSE` por `SOLO_PREVIEW <- TRUE` y ejecútalo entero (botón "Source"). Tarda poco y no calcula nada todavía. Enseña las procedencias y servicios que entran y los que no, y cuántos resultados hay en cada grupo. Al acabar se para con el mensaje "Vista previa completada", que no es un error.
6. Si todo cuadra, vuelve a poner `SOLO_PREVIEW <- FALSE` y ejecútalo. El cálculo puede tardar muchas horas, así que mejor en un ordenador que no haga falta y que no se suspenda.

El resultado es un Excel que se guarda en `C:/IRB_hemograma_datos/resultados`. Los intervalos definitivos están en la hoja `Resultados_Finales`.

## Columnas que usa

La extracción es la "Consulta de resultados avanzada", con una fila por petición y una columna por prueba. El script solo carga estas columnas y no lee las demás.

| Para qué | Columnas |
|---|---|
| Petición | `Fecha`, `Procedencia`, `Servicio` |
| Paciente | `Nº Historia`, `Sexo`, `Fecha nacimiento` |
| Serie roja | `HEMATIES`, `HEMOGLOBINA`, `HEMATOCRITO`, `VOLUMEN CORPUSCULAR MEDIO`, `MCH`, `MCHC`, `RDW-CV` |
| Serie blanca | `LEUCOCITOS`, `NEUTROFILOS %`, `LINFOCITOS%`, `MONOCITOS%`, `EOSINOFILOS%`, `BASOFILOS%`, `NEUTROFILOS`, `LINFOCITOS`, `MONOCITOS`, `EOSINÓFILOS`, `BASÓFILOS` |
| Plaquetas | `PLAQUETAS`, `MPV` |

Si se puede, es mejor sacar la extracción solo con estas columnas. No hacen falta el nombre, el DNI, el número sanitario, el médico, los diagnósticos ni los tratamientos. En `ejemplo/plantilla_exportacion.csv` hay un ejemplo inventado.

## Dónde quedan los datos de los pacientes

- La extracción y los resultados van en una carpeta aparte, fuera de la del script. Si `CARPETA_DATOS` está dentro de la carpeta del script, o en OneDrive, Dropbox, Google Drive o iCloud, el script se para antes de leer nada.
- El Excel de resultados y las gráficas solo llevan recuentos e intervalos por grupo. No hay ninguna fila ni ningún código de paciente.
- Al terminar, el script borra de la memoria de R los datos leídos. Si se para a medias o se usa `SOLO_PREVIEW`, siguen en memoria, así que al cerrar RStudio no guardes el espacio de trabajo.
- Para comparar entre hospitales solo hay que compartir el Excel de resultados. **La extracción no se comparte, no se manda por correo y no se sube a este repositorio.**

## Cosas a tener en cuenta

- **Versión de refineR.** El script pide la 2.0.0 y se para si hay otra, para que no haya dudas al comparar. El motor de cálculo de la 1.6.2 y la 2.0.0 es el mismo, así que los resultados se pueden comparar con los que se hayan hecho con cualquiera de las dos. La 2.0.1, de diciembre de 2026, cambia la forma de estimar el redondeo de los datos.
- **Centros y servicios.** En la vista previa hay que mirar que estén todos los centros de Atención Primaria y cuántas peticiones son de matronas, porque el embarazo cambia el hemograma. Si fueran muchas, hay que decidirlo igual para los dos hospitales.
- **Sexo.** "M" se lee como mujer y "H" como hombre. Hay que confirmar que en la extracción es así. Si aparece algún valor que no conoce, por ejemplo "F", el script se para.
- **Fechas.** El script detecta solo si vienen como día/mes o mes/día. Si hay mezcla se para.
- **RDW.** Se usa el RDW-CV, que va en % como en La Paz.
- **Las columnas "Teorico" del resultado comparan con los intervalos en uso en La Paz**, no con los de San Juan.
- Si falta una columna o un filtro no deja ninguna petición, el script se para y dice qué ha encontrado. Todo se corrige en el apartado A, al principio del script.

## Qué hay en cada sitio

| Archivo | Para qué sirve |
|---|---|
| `IRB_hemograma_refineR.R` | El script |
| `IRB_hemograma.Rproj` | Para abrir el proyecto en RStudio con las rutas ya puestas |
| `tablas/Grupos_sexo_edad_hemograma.xlsx` | Grupos de sexo y edad de partida, con los intervalos en uso en La Paz |
| `tablas/Tabla_VB_IRB.xlsx` | Variación biológica de cada prueba (base de datos de la EFLM) |
| `ejemplo/plantilla_exportacion.csv` | Ejemplo inventado de la extracción |
