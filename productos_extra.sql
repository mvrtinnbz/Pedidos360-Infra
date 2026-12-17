-- Productos adicionales para que las recomendaciones por categoria se vean funcionando.
-- Categorias existentes: Calzado, Protecciones, Accesorios, Balones, Padel (5 productos por categoria en total).
SET NAMES utf8mb4;

INSERT INTO productos (nombre, descripcion, precio, stock, categoria) VALUES
-- Calzado
('Zapatillas Running Nike Pegasus', 'Zapatillas de running con amortiguación reactiva para largas distancias.', 109990, 12, 'Calzado'),
('Zapatos de Fútbol Puma Future', 'Botines livianos para césped natural con ajuste ceñido.', 79990, 10, 'Calzado'),
('Zapatillas de Básquetbol Under Armour', 'Caña media y buen agarre para canchas de interior.', 94990, 8, 'Calzado'),
('Zapatillas Urbanas Adidas Court', 'Estilo casual para el día a día con suela de goma resistente.', 64990, 15, 'Calzado'),
-- Protecciones
('Espinilleras Adidas Tiro', 'Espinilleras ligeras con ajuste anatómico para fútbol.', 19990, 20, 'Protecciones'),
('Rodilleras Deportivas Mueller', 'Rodilleras elásticas de compresión para vóleibol y básquetbol.', 17990, 18, 'Protecciones'),
('Guantes de Arquero Reusch', 'Guantes con palma de látex y buen agarre para arqueros.', 34990, 9, 'Protecciones'),
('Protector Bucal Shock Doctor', 'Protector bucal moldeable para deportes de contacto.', 12990, 25, 'Protecciones'),
-- Accesorios
('Mochila Deportiva Nike Brasilia', 'Mochila resistente con compartimento para zapatillas.', 32990, 14, 'Accesorios'),
('Botella Térmica 750 ml', 'Botella de acero inoxidable que mantiene el frío por 12 horas.', 14990, 30, 'Accesorios'),
('Muñequeras Deportivas Nike (par)', 'Muñequeras absorbentes de algodón para entrenamiento.', 8990, 40, 'Accesorios'),
('Bolso Deportivo Adidas Duffel', 'Bolso amplio de viaje para equipo deportivo.', 39990, 11, 'Accesorios'),
-- Balones
('Balón de Básquetbol Spalding TF-1000', 'Balón de cuero sintético para uso en interior.', 44990, 12, 'Balones'),
('Balón de Vóleibol Mikasa V200W', 'Balón oficial de vóleibol, tamaño 5.', 39990, 10, 'Balones'),
('Balón de Fútbol Nike Pitch', 'Balón de fútbol tamaño 5 para entrenamiento y partidos.', 24990, 22, 'Balones'),
('Balón de Futsal Select', 'Balón de futsal de bote controlado para cancha dura.', 27990, 16, 'Balones'),
-- Padel
('Pelotas de Padel Head Pro (tubo x3)', 'Pelotas de presión constante para pádel competitivo.', 9990, 35, 'Padel'),
('Paletero Bullpadel', 'Paletero con espacio para dos palas y accesorios.', 49990, 7, 'Padel'),
('Overgrip Wilson (pack x3)', 'Cubregrips antideslizantes para palas de pádel.', 6990, 50, 'Padel'),
('Zapatillas de Padel Babolat Contact', 'Zapatillas con suela de espiga para canchas de pádel.', 84990, 9, 'Padel');
