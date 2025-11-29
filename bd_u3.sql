-- Agregado manualmente para asegurar la creación y uso de la BD
CREATE DATABASE IF NOT EXISTS `bd_u3`;
USE `bd_u3`;

-- --------------------------------------------------------
-- A partir de aqui es el contenido original de tu archivo
-- --------------------------------------------------------

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Base de datos: `bd_u3`
--

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `asistencias`
--

CREATE TABLE `asistencias` (
  `id` int(11) NOT NULL,
  `id_usuario` int(11) DEFAULT NULL,
  `latitud` decimal(10,8) NOT NULL,
  `longitud` decimal(11,8) NOT NULL,
  `direccion` varchar(255) DEFAULT NULL,
  `fecha` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Volcado de datos para la tabla `asistencias`
--

INSERT INTO `asistencias` (`id`, `id_usuario`, `latitud`, `longitud`, `direccion`, `fecha`) VALUES
(1, 5, 20.64711230, -100.40595660, 'Calle Diamante, Libertad, Misión Bucareli Norte, Delegación Epigmenio González, Santiago de Querétaro, Municipio de Querétaro, Querétaro, 76148, México', '2025-11-28 05:57:46'),
(2, 5, 20.64711230, -100.40595660, 'Calle Diamante, Libertad, Misión Bucareli Norte, Delegación Epigmenio González, Santiago de Querétaro, Municipio de Querétaro, Querétaro, 76148, México', '2025-11-28 06:47:45'),
(3, 5, 20.64711230, -100.40595660, 'Calle Diamante, Libertad, Misión Bucareli Norte, Delegación Epigmenio González, Santiago de Querétaro, Municipio de Querétaro, Querétaro, 76148, México', '2025-11-28 06:53:20'),
(4, 5, 21.30366950, -100.06953670, 'Xichú, Guanajuato, 37930, México', '2025-11-29 03:16:58'),
(5, 5, 21.30366950, -100.06953670, 'Xichú, Guanajuato, 37930, México', '2025-11-29 03:16:59'),
(6, 5, 21.07075830, -100.17771960, 'Calle Hidalgo, Tierra Blanca, Guanajuato, 37974, México', '2025-11-29 03:21:07'),
(7, 5, 21.30366950, -100.06953670, 'Xichú, Guanajuato, 37930, México', '2025-11-29 03:43:21'),
(8, 5, 21.30366950, -100.06953670, 'Xichú, Guanajuato, 37930, México', '2025-11-29 03:44:07'),
(9, 5, 21.30366950, -100.06953670, 'Xichú, Guanajuato, 37930, México', '2025-11-29 03:52:32'),
(10, 5, 21.07075480, -100.17772090, 'Calle Hidalgo, Tierra Blanca, Guanajuato, 37974, México', '2025-11-29 04:20:49'),
(11, 5, 21.07074620, -100.17774580, 'Calle Hidalgo, Tierra Blanca, Guanajuato, 37974, México', '2025-11-29 19:04:53');

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `entregas`
--

CREATE TABLE `entregas` (
  `id` int(11) NOT NULL,
  `id_paquete` int(11) DEFAULT NULL,
  `id_repartidor` int(11) DEFAULT NULL,
  `latitud` decimal(10,8) NOT NULL,
  `longitud` decimal(11,8) NOT NULL,
  `direccion_actual` varchar(255) DEFAULT NULL,
  `ruta_evidencia` varchar(255) DEFAULT NULL,
  `fecha_entrega` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Volcado de datos para la tabla `entregas`
--

INSERT INTO `entregas` (`id`, `id_paquete`, `id_repartidor`, `latitud`, `longitud`, `direccion_actual`, `ruta_evidencia`, `fecha_entrega`) VALUES
(1, 3, 5, 20.64711230, -100.40595660, 'Calle Diamante, Libertad, Misión Bucareli Norte, Delegación Epigmenio González, Santiago de Querétaro, Municipio de Querétaro, Querétaro, 76148, México', 'media_storage\\evidencia_3_1764312794.jpg', '2025-11-28 06:53:15'),
(2, 4, 5, 21.30366950, -100.06953670, 'Xichú, Guanajuato, 37930, México', 'media_storage\\evidencia_4_1764386275.jpg', '2025-11-29 03:17:58'),
(3, 5, 5, 21.30366950, -100.06953670, 'Xichú, Guanajuato, 37930, México', 'media_storage\\evidencia_5_1764387159.jpg', '2025-11-29 03:32:41'),
(4, 6, 5, 21.30366950, -100.06953670, 'Xichú, Guanajuato, 37930, México', 'media_storage\\evidencia_6_1764387815.jpg', '2025-11-29 03:43:36'),
(5, 7, 5, 21.30366950, -100.06953670, 'Xichú, Guanajuato, 37930, México', 'media_storage\\evidencia_7_1764388493.jpg', '2025-11-29 03:54:54'),
(6, 9, 5, 21.07075910, -100.17771730, 'Calle Hidalgo, Tierra Blanca, Guanajuato, 37974, México', 'media_storage\\evidencia_9_1764391896.jpg', '2025-11-29 04:51:39');

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `fotos`
--

CREATE TABLE `fotos` (
  `id` int(11) NOT NULL,
  `descripcion` varchar(255) NOT NULL,
  `ruta` varchar(255) NOT NULL,
  `fecha` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `paquetes`
--

CREATE TABLE `paquetes` (
  `id` int(11) NOT NULL,
  `direccion_entrega` varchar(255) NOT NULL,
  `descripcion` varchar(255) DEFAULT NULL,
  `id_repartidor` int(11) DEFAULT NULL,
  `entregado` tinyint(1) DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Volcado de datos para la tabla `paquetes`
--

INSERT INTO `paquetes` (`id`, `direccion_entrega`, `descripcion`, `id_repartidor`, `entregado`) VALUES
(1, 'Av. Vallarta 2020, GDL', 'Laptop Gamer', 3, 0),
(2, 'Calle Colon 500, CDMX', 'Documentos Legales', 3, 0),
(3, 'Av. Pie De La Cuesta', 'Pantallas', 5, 1),
(4, 'Av. Pie De La Cuesta', 'Pantallas', 5, 1),
(5, 'Av. Pie de la cuesta', 'Monitores', 5, 1),
(6, 'Av. Pie de la cuesta', 'Teclados', 5, 1),
(7, 'Av. Pie de la cuesta', 'Mouse', 5, 1),
(8, 'Av. Pie de la cuesta', 'Teclado', 5, 0),
(9, 'Av. Pie de la Cuesta', 'Altavozes', 5, 1),
(10, '20.652330970821534, -100.40129316914918', '5 Altavozes', 5, 0);

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `roles`
--

CREATE TABLE `roles` (
  `id` int(11) NOT NULL,
  `nombre` varchar(50) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Volcado de datos para la tabla `roles`
--

INSERT INTO `roles` (`id`, `nombre`) VALUES
(3, 'Agente');

-- --------------------------------------------------------

--
-- Estructura de tabla para la tabla `usuarios`
--

CREATE TABLE `usuarios` (
  `id` int(11) NOT NULL,
  `usuario` varchar(50) NOT NULL,
  `password` varchar(255) NOT NULL,
  `nombre_completo` varchar(100) DEFAULT NULL,
  `id_rol` int(11) NOT NULL DEFAULT 3,
  `fecha_registro` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Volcado de datos para la tabla `usuarios`
--

INSERT INTO `usuarios` (`id`, `usuario`, `password`, `nombre_completo`, `id_rol`, `fecha_registro`) VALUES
(3, 'agente', '5c6f66c141d69d7b93193e25d2091447', 'Roberto Repartidor', 3, '2025-11-28 05:11:08'),
(5, 'Uriel', '4dae8edd4b2cdd15e95d0a5b3cf1a18f', 'Uriel Gutiérrez García', 3, '2025-11-28 05:44:35');

--
-- Índices para tablas volcadas
--

--
-- Indices de la tabla `asistencias`
--
ALTER TABLE `asistencias`
  ADD PRIMARY KEY (`id`),
  ADD KEY `id_usuario` (`id_usuario`);

--
-- Indices de la tabla `entregas`
--
ALTER TABLE `entregas`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `id_paquete` (`id_paquete`),
  ADD KEY `id_repartidor` (`id_repartidor`);

--
-- Indices de la tabla `fotos`
--
ALTER TABLE `fotos`
  ADD PRIMARY KEY (`id`);

--
-- Indices de la tabla `paquetes`
--
ALTER TABLE `paquetes`
  ADD PRIMARY KEY (`id`),
  ADD KEY `id_repartidor` (`id_repartidor`);

--
-- Indices de la tabla `roles`
--
ALTER TABLE `roles`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `nombre` (`nombre`);

--
-- Indices de la tabla `usuarios`
--
ALTER TABLE `usuarios`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `usuario` (`usuario`),
  ADD KEY `id_rol` (`id_rol`);

--
-- AUTO_INCREMENT de las tablas volcadas
--

--
-- AUTO_INCREMENT de la tabla `asistencias`
--
ALTER TABLE `asistencias`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=12;

--
-- AUTO_INCREMENT de la tabla `entregas`
--
ALTER TABLE `entregas`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- AUTO_INCREMENT de la tabla `fotos`
--
ALTER TABLE `fotos`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de la tabla `paquetes`
--
ALTER TABLE `paquetes`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=11;

--
-- AUTO_INCREMENT de la tabla `usuarios`
--
ALTER TABLE `usuarios`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- Restricciones para tablas volcadas
--

--
-- Filtros para la tabla `asistencias`
--
ALTER TABLE `asistencias`
  ADD CONSTRAINT `asistencias_ibfk_1` FOREIGN KEY (`id_usuario`) REFERENCES `usuarios` (`id`);

--
-- Filtros para la tabla `entregas`
--
ALTER TABLE `entregas`
  ADD CONSTRAINT `entregas_ibfk_1` FOREIGN KEY (`id_paquete`) REFERENCES `paquetes` (`id`),
  ADD CONSTRAINT `entregas_ibfk_2` FOREIGN KEY (`id_repartidor`) REFERENCES `usuarios` (`id`);

--
-- Filtros para la tabla `paquetes`
--
ALTER TABLE `paquetes`
  ADD CONSTRAINT `paquetes_ibfk_1` FOREIGN KEY (`id_repartidor`) REFERENCES `usuarios` (`id`);

--
-- Filtros para la tabla `usuarios`
--
ALTER TABLE `usuarios`
  ADD CONSTRAINT `usuarios_ibfk_1` FOREIGN KEY (`id_rol`) REFERENCES `roles` (`id`);
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;