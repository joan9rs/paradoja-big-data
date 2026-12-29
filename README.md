# La paradoja del Big Data: cuando más datos dan peores respuestas

Trabajo de Fin de Grado en Ciencia de Datos (Universitat de València, 2026), *Limitaciones de grandes conjuntos de datos de baja calidad*.
Autor: Joan Rodríguez Soriano.

**En una frase:** una encuesta con unas 250.000 respuestas semanales llegó a estimar la vacunación en EE. UU. con la misma precisión que una muestra aleatoria de menos de 10 personas.

![Estimaciones de vacunación frente al dato real](figuras/vacunacion_estimaciones.png)

## La pregunta

Solemos pensar que con más datos se acierta más. Eso es cierto si la muestra es aleatoria. Si no lo es, el sesgo no desaparece al añadir datos, y los intervalos de confianza se estrechan alrededor de un valor equivocado.

Este trabajo mide ese efecto con el marco de Xiao-Li Meng (2018), que descompone el error de una media en tres factores:

> error = calidad de los datos × cantidad de datos × dificultad del problema

La calidad se mide con la **correlación de defecto de datos (d.d.c.)**: la relación entre lo que se quiere medir y el hecho de aparecer en la muestra. En una muestra aleatoria es cero en promedio.

## Resultados

### 1. Vacunación contra la COVID-19 en EE. UU. (mayo de 2021)

Replicación de Bradley et al. (*Nature*, 2021).

| Encuesta | Respuestas (última oleada) | Error | Tamaño de muestra efectivo |
|---|---:|---:|---:|
| Delphi-Facebook | 163.650 | +16,6 puntos | ≈ 9 |
| Census Household Pulse | 78.467 | +14,3 puntos | ≈ 12 |
| Axios-Ipsos | 1.078 | +4,2 puntos | ≈ 138 |

La conclusión se mantiene aunque el dato de referencia tuviera un error del 10 %: el tamaño efectivo de Delphi-Facebook estaría entre 5 y 20.

![Tamaño de muestra efectivo](figuras/vacunacion_n_efectivo.png)

### 2. Elecciones presidenciales de EE. UU. de 2016

Replicación de Meng (2018) con la encuesta CCES.

- La encuesta infraestimó el voto a Trump en 50 de los 51 territorios.
- La d.d.c. media es de solo −0,0045, pero basta para que las estimaciones empeoren en los estados con más votantes.
- Solo 2 de los 51 territorios quedan dentro del margen de error habitual.

![Error según el tamaño del estado](figuras/elecciones_paradoja.png)

### 3. Análisis propios

- **¿Eran votantes indecisos?** Solo en parte. Contar a los indecisos de tendencia republicana como votantes de Trump reduce la d.d.c. media un 17 %.
- **¿Fue igual en todos los estados?** No. El sesgo fue mayor en los estados republicanos (−0,0062) que en los demócratas (−0,0026). Esto encaja mejor con un problema de cobertura de la encuesta que con votantes que ocultan su opinión.

![Sesgo por tipo de estado](figuras/elecciones_por_grupo.png)

## Cómo reproducirlo

Necesitas R 4.2 o posterior y conexión a internet la primera vez.

```r
install.packages(c("ddi", "dplyr", "tidyr", "ggplot2"))
```

```bash
Rscript ejecutar.R
```

Si `ddi` no está disponible en CRAN, instálalo con `remotes::install_github("kuriwaki/ddi")`.

| Ruta | Contenido |
|---|---|
| `R/00_datos.R` | Descarga los datos de vacunación |
| `R/01_elecciones_2016.R` | Replicación electoral y análisis propios |
| `R/02_vacunacion_covid.R` | Replicación de vacunación y análisis de sensibilidad |
| `figuras/`, `resultados/` | Gráficos y tablas que generan los scripts |

El código parte del anexo de la memoria, reorganizado para que se ejecute de principio a fin. Aquí se usa la serie del CDC ya procesada por los autores; en la memoria se reconstruyó a partir de los datos brutos.

## Datos y referencias

Los datos no se incluyen en el repositorio y pertenecen a sus autores.

- Meng, X.-L. (2018). Statistical paradises and paradoxes in big data (I). *The Annals of Applied Statistics*, 12(2). Datos: paquete [`ddi`](https://github.com/kuriwaki/ddi).
- Bradley, V. C. et al. (2021). [Unrepresentative big surveys significantly overestimated US vaccine uptake](https://doi.org/10.1038/s41586-021-04198-4). *Nature*, 600. Datos: [repositorio de replicación](https://github.com/vcbradley/ddc-vaccine-US).
