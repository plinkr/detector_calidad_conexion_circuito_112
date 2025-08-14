#  detector_calidad_conexion

APK básico para detectar la calidad de conexión desde el móvil, haciendo httping a https://www.etecsa.cu
--
La aplicación realiza 10 peticiones HTTP a https://www.etecsa.cu y mide el tiempo promedio de respuesta (ping). Si el promedio es bajo, se considera que tienes una buena conexión. Si es alto, es probable que tengas una mala conexión y que el circuito esté apagado. En caso de duda, se utiliza la mediana como desempate.

Se utiliza https://www.etecsa.cu porque no consume datos móviles en Cuba cuando se usa una línea de ETECSA.
