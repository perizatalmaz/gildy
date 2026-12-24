import { ref, computed, watch } from 'vue'
import { tasks } from '../data/tasks'
import { currentUser } from './auth'

// Формирование ключа для localStorage с учетом пользователя
// Базовое имя_имя текущего юзера
// Если юзер есть, вернется строка 'базовоеИмя_юзер', иначе null
function storageKey(base) {
  return currentUser.value ? `${base}_${currentUser.value}` : base
}

// Загрузка активного задания
function loadActiveTaskId() {
  try {
    const savedId = localStorage.getItem(storageKey('activeTaskId'))
    return savedId ? Number(savedId) : null
  } catch (error) {
    console.error('Не удалось загрузить выбранное задание:', error)
    return null
  }
}

// Загрузка выполненного задания
// JSON парсит строку в массив
function loadCompletedTaskIds() {
  try {
    return JSON.parse(localStorage.getItem(storageKey('completedTaskIds'))) || []
  } catch (error) {
    console.error('Не удалось загрузить выполненные задания:', error)
    return []
  }
}

// Реактивные переменная и массив. В скобках начальные значения
export const activeTaskId = ref(loadActiveTaskId())
export const completedTaskIds = ref(loadCompletedTaskIds())

// Текущий уровень определяется по количеству выполненных заданий (0, 1, 2, 3, 4)
// computed - вычисляемое реактивное значение
// Пересчитывается, когда меняется completedTaskIds
export const currentLevel = computed(() => {
  return Math.floor(completedTaskIds.value.length / 4)
})

// Четыре задания текущего уровня
// По количеству выполненных заданий определяется level
// В результате создается новый массив с заданиям, у которых level совпадает
// с текущим уровнем сложности (определенному по кол-ву выполнен. заданий)
export const currentTasks = computed(() => {
  const levels = ['Начальный', 'Средний', 'Сложный', 'Особый']
  const level = levels[currentLevel.value]

  if (!level) {
    return []
  }

  return tasks.filter(task => task.level === level)
})

// Полные данные активного задания
// Достаются из массива заданий по id активного
export const activeTask = computed(() => {
  return tasks.find(task => task.id === activeTaskId.value) || null
})

// Выбор задания (оно становится активным)
export function selectTask(taskId) {
  if (completedTaskIds.value.includes(taskId)) {
    return
  }
  // Если текущее задание не относится к текущему уровню сложности
  if (!currentTasks.value.some(task => task.id === taskId)) {
    return
  }

  activeTaskId.value = taskId
}

// Завершение задания
// Если задание активно и еще не выполнено, оно добавится в 
export function completeTask(taskId) {
  if (taskId !== activeTaskId.value) {
    return
  }
  if (completedTaskIds.value.includes(taskId)) {
    return
  }

  completedTaskIds.value.push(taskId)
  activeTaskId.value = null
}

// Сохранение активного задания
// Если активное задание изменилось, переписывается его идентификатор
watch(activeTaskId, (newId) => {
  try {
    if (newId === null) {
      localStorage.removeItem(storageKey('activeTaskId'))
    } else {
      localStorage.setItem(storageKey('activeTaskId'), String(newId))
    }
  } catch (error) {
    console.error('Не удалось сохранить выбранное задание:', error)
  }
})

// Сохранение выполенных заданий
// Если массив выполненных заданий изменился (добавилось новое), 
// массив превращается в строку и записывается в хранилище
// deep: true - благодаря нему watch реагирует на добавление/удаление в массиве
watch(completedTaskIds, (newIds) => {
  try {
    localStorage.setItem(storageKey('completedTaskIds'), JSON.stringify(newIds))
  } catch (error) {
    console.error('Не удалось сохранить выполненные задания:', error)
  }
}, { deep: true })

// Проверяет, подходит ли зелье для активного задания
// Проверяется наличие условия в задании, 
// затем сравнивается условие с соответствующей характеристикой зелья
// Флажок success будет true, только если все проверки по условиям прошли
export function checkPotion(task, potion) {
  if (!task || !potion) {
    return {
      success: false,
      failedRequirements: ['Нет активного задания или выбранного зелья.']
    }
  }

  const failedRequirements = []

  if (task.minStrength !== undefined && Number(potion.strength) < task.minStrength) {
    failedRequirements.push(
      `Недостаточная сила: требуется ${task.minStrength}%, а у зелья ${potion.strength}%.`
    )
  }

  if (task.minDuration !== undefined && Number(potion.duration) < task.minDuration) {
    failedRequirements.push(
      `Недостаточная длительность: требуется ${task.minDuration} сек., а у зелья ${potion.duration} сек.`
    )
  }

  if (
    task.noSideEffect &&
    potion.sideEffect &&
    potion.sideEffect !== 'Отсутствует'
  ) {
    failedRequirements.push(
      `У зелья есть побочный эффект: ${potion.sideEffect}. Требуется зелье без побочных эффектов.`
    )
  }

  if (task.requiredEffect !== undefined && potion.mainEffect !== task.requiredEffect) {
    failedRequirements.push(
      `Неподходящий эффект: требуется «${task.requiredEffect}», а у зелья «${potion.mainEffect}».`
    )
  }

  return {
    success: failedRequirements.length === 0,
    failedRequirements
  }
}

// Сбрасывает весь прогресс выполнения заданий.
export function resetTasks() {
  completedTaskIds.value = []
  activeTaskId.value = null
}
