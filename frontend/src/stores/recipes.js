import { ref, computed, watch } from 'vue'
import { recipes } from '../data/recipes'
import { currentUser } from './auth'

// Формирование ключа для localStorage с учетом пользователя
// Базовое имя_имя текущего юзера
// Если юзер есть, вернется строка 'базовоеИмя_юзер', иначе null
function storageKey(base) {
  return currentUser.value ? `${base}_${currentUser.value}` : base
}

// Загрузка id разблокированных рецептов
function loadUnlockedRecipeIds() {
  try {
    return JSON.parse(localStorage.getItem(storageKey('unlockedRecipeIds'))) || []
  } catch (error) {
    console.error('Не удалось загрузить открытые рецепты:', error)
    return []
  }
}

// Массив id открытых рецептов. Изначально будет пустым
export const unlockedRecipeIds = ref(loadUnlockedRecipeIds())

// Проверка, открыт ли рецепт (true/false)
export function isRecipeUnlocked(recipeId) {
  return unlockedRecipeIds.value.includes(recipeId)
}

// Открытие рецепта по названию и типу эфеекта
export function unlockRecipe(effectName, type) {
  const recipe = recipes.find(
    item => item.type === type && item.name === effectName
  )

  if (!recipe) {
    return null
  }
  if (isRecipeUnlocked(recipe.id)) {
    return null
  }

  unlockedRecipeIds.value.unshift(recipe.id)
  return recipe
}

// Сброс открытых рецептов
export function resetRecipes() {
  unlockedRecipeIds.value = []
}

// Список рецептов для отображения: все рецепты по возрастанию ID
export const recipesForDisplay = computed(() => {
  // Для каждого id открытого рецепта находится объект рецепта в recipes
  // Остаются только найденные, сортируются по возрастанию
  const opened = unlockedRecipeIds.value
    .map(id => recipes.find(recipe => recipe.id === id))
    .filter(Boolean)
    .sort((a, b) => a.id - b.id)

  // Остаются рецепты, которых нет среди открытых (отсортированные)
  const closed = recipes
    .filter(recipe => !unlockedRecipeIds.value.includes(recipe.id))
    .sort((a, b) => a.id - b.id)

  return [...opened, ...closed]
})

// При изменении открытых рецептов новые id добавляются в JSON
watch(
  unlockedRecipeIds,
  (newIds) => {
    try {
      localStorage.setItem(storageKey('unlockedRecipeIds'), JSON.stringify(newIds))
    } catch (error) {
      console.error('Не удалось сохранить открытые рецепты:', error)
    }
  },
  { deep: true }
)