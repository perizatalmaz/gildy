import { ref } from 'vue'

// Загрузка текущего юзера из localStorage
function loadUser() {
  try {
    return localStorage.getItem('currentUser') || null
  } catch (error) {
    console.error('Не удалось загрузить пользователя:', error)
    return null
  }
}

// Загрузка всех зарегистрированных юзеров (пока в localStorage)
function loadUsers() {
  try {
    return JSON.parse(localStorage.getItem('users')) || {}
  } catch (error) {
    console.error('Не удалось загрузить пользователей:', error)
    return {}
  }
}

// Текущий юзер
export const currentUser = ref(loadUser())

// Регистрация: имя + пароль. Возвращает success и error
export function register(username, password) {
  const name = username.trim()
  if (!name) {
    return { success: false, error: 'Введите имя' }
  }
  if (!password) {
    return { success: false, error: 'Введите пароль' }
  }

  // Загрузка зареганых юзеров  (словарь)
  const users = loadUsers()

  if (users[name]) {
    return { success: false, error: 'Пользователь с таким именем уже существует' }
  }

  // В словарь записывается users["name"] = "password"
  users[name] = password
  localStorage.setItem('users', JSON.stringify(users))

  return { success: true }
}

// Вход: имя + пароль. Возвращает success и error
export function login(username, password) {
  const name = username.trim()
  if (!name) {
    return { success: false, error: 'Введите имя' }
  }
  if (!password) {
    return { success: false, error: 'Введите пароль' }
  }

  const users = loadUsers()

  if (!users[name]) {
    return { success: false, error: 'Пользователь не найден' }
  }

  if (users[name] !== password) {
    return { success: false, error: 'Неверный пароль' }
  }

  currentUser.value = name
  localStorage.setItem('currentUser', name)

  return { success: true }
}

export function logout() {
  currentUser.value = null
  localStorage.removeItem('currentUser')

  // Перезагрузка страницы
  location.reload()
}