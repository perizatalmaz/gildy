<template>
  <div class="login-background">
    <main class="login-page">
      <h1>{{ isRegister ? 'Регистрация' : 'Вход' }}</h1>

      <!-- Отправка формы без перезагрузки -->
      <form @submit.prevent="handleSubmit">
        <input
          v-model="username"
          type="text"
          placeholder="Имя"
        />

        <input
          v-model="password"
          type="password"
          placeholder="Пароль"
        />

        <button type="submit" :disabled="!username.trim() || !password">
          {{ isRegister ? 'Зарегистрироваться' : 'Войти' }}
        </button>
      </form>

      <p v-if="error" class="login-error">{{ error }}</p>

      <button class="switch-mode" @click="toggleMode">
        {{ isRegister ? 'Уже есть аккаунт? Войти' : 'Нет аккаунта? Зарегистрироваться' }}
      </button>
    </main>
  </div>
</template>

<script setup>
import { ref } from 'vue'
import { useRoute } from 'vue-router'
import { login, register } from '../stores/auth'
import '../assets/Login.css'

const username = ref('')
const password = ref('')
const error = ref('')
// Режим формы (false = вход)
const isRegister = ref(false)

// Текущий маршрут
const route = useRoute()

// Обработка отправки
function handleSubmit() {
  error.value = ''

  // Если регистрация
  if (isRegister.value) {
    const result = register(username.value, password.value)

    // Если ошибка - сообщени
    if (!result.success) {
      error.value = result.error
      return
    }

    // Регистрация успешна - переход на Вход
    isRegister.value = false
    password.value = ''
    return
  }

  // Вход
  const result = login(username.value, password.value)

  // Если ошибка - сообщение
  if (!result.success) {
    error.value = result.error
    return
  }

  // route.query.redirect - куда пытался попасть или на галвную
  location.href = route.query.redirect || '/'
}

// Переключение режима и сброс ошибкаи
function toggleMode() {
  isRegister.value = !isRegister.value
  error.value = ''
}
</script>