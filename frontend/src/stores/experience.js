import { ref, computed, watch } from 'vue'
import { currentUser } from './auth'

// Формирование ключа для localStorage с учетом пользователя
// Базовое имя_имя текущего юзера
// Если юзер есть, вернется строка 'базовоеИмя_юзер', иначе null
function storageKey(base) {
  return currentUser.value ? `${base}_${currentUser.value}` : base
}

// Загрузка опыта из localStorage
function loadExperience() {
  try {
    return Number(localStorage.getItem(storageKey('experience'))) || 0
  } catch (error) {
    console.error('Не удалось загрузить опыт:', error)
    return 0
  }
}

// Опыт
export const experience = ref(loadExperience())

// Начисление опыта к experience
export function addExperience(amount) {
  if (!amount || amount <= 0) {
    return
  }
  experience.value += amount
}

// Сброс опыта
export function resetExperience() {
  experience.value = 0
}

// Ранг по опыту, пересчитывается при изменении experience
export const rank = computed(() => {
  const xp = experience.value
  if (xp <= 490) {
    return 'Ученик алхимика'
  }
  if (xp <= 980) {
    return 'Подмастерье алхимика'
  }
  if (xp <= 1470) {
    return 'Искусный алхимик'
  }
  if (xp <= 1960) {
    return 'Мастер алхимии'
  }
  return 'Верховный алхимик'
})

// Опыт за открытие рецепта по рангу (словарь)
const experienceByRank = {
  1: 10,
  2: 20,
  3: 35,
  special: 50
}

// Начисление опыта за рецепт
export function addRecipeExperience(rank) {
  const amount = experienceByRank[rank]
  if (amount) {
    addExperience(amount)
  }
}

// Сохранение опыта в localStorage под ключем юзера
watch(
  experience,
  (newXp) => {
    try {
      localStorage.setItem(storageKey('experience'), String(newXp))
    } catch (error) {
      console.error('Не удалось сохранить опыт:', error)
    }
  },
  { deep: true }
)