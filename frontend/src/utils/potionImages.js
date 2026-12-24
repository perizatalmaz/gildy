// Массовый импорт файлов по шаблону пути
// Словарь всех картинок зелий
const images = import.meta.glob(
  '../assets/images/potions/*',
  {
    eager: true,
    import: 'default'
  }
)

// Функция получает id цвета и возвращает URL картинки
export function getPotionImage(color) {
  // Превращение объекта images в массив пар ключ - значение
  const image = Object.entries(images).find(([path]) => {
    // Проверка совпадения имени картинки с id цвета
    return path.split('/').pop().split('.')[0] === String(color)
  })
  // Если картинка найдена, возвращается URL картинки
  return image ? image[1] : ''
}