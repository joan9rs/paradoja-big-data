# Reproduce todo el análisis: Rscript ejecutar.R

# Los scripts llevan acentos: hace falta una sesión de R en UTF-8
if (!l10n_info()[["UTF-8"]]) {
  for (idioma in c("C.UTF-8", "es_ES.UTF-8", "en_US.UTF-8")) {
    if (suppressWarnings(Sys.setlocale("LC_CTYPE", idioma)) != "") break
  }
}
if (!l10n_info()[["UTF-8"]]) stop("R no está en UTF-8. En Windows, usa R 4.2 o posterior.")

for (script in c("R/00_datos.R", "R/01_elecciones_2016.R", "R/02_vacunacion_covid.R")) {
  source(script, encoding = "UTF-8")
}
