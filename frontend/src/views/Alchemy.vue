<template>
  <main class="alchemy-page">
    <div v-if="recipeMessage" class="recipe-notification">
      {{ recipeMessage }}
    </div>
    <div class="page-header">

    <button class="reset-tasks-button" @click="resetTaskProgress">
      Сбросить задания
    </button>
    <button class="reset-tasks-button" @click="reloadCollection">
      Обновить зелья
    </button>
      <h1>Алхимический стол</h1>

      <p>Чтобы выполинть задание, откройте нужное зелье и нажмите кнопку "Отправить на проверку".</p>
      <p>Если условия задания будут соблюдены, задание будет выполненым.</p>
      <p>Работает только если есть Активное задание.</p>
    </div>

    <section class="alchemy-task">
      <div class="task-heading">

        <p v-if="!activeTask" class="no-active-task">
          Активных заданий нет
        </p>

        <!-- activeTask - объект задания -->
        <template v-else>
          <button
            class="task-status task-toggle"
            @click="showTaskDetails = !showTaskDetails"
          >
            {{ activeTask.title }}
          </button>
        </template>
      </div>

      <p
        v-if="checkMessage"
        class="task-check-message"
        :class="checkMessageType"
      >
        {{ checkMessage }}
      </p>

      <div v-if="activeTask && showTaskDetails" class="task-details">
        <p>{{ activeTask.description }}</p>

        <ul>
          <li
            v-for="requirement in activeTask.requirements"
            :key="requirement"
          >
            {{ requirement }}
          </li>
        </ul>

        <p>Вознаграждение: {{ activeTask.reward }}</p>
        <p>Очки опыта: {{ activeTask.experience }}</p>
      </div>
    </section>

    <!-- Рецепты -->
    <section class="recipes-section">
      <div class="recipes-heading">
        <h2>Рецепты</h2>
      </div>
      <button @click="resetRecipeProgress">
        Сбросить рецепты
      </button>

      <button @click="resetExperienceProgress">
        Сбросить опыт
      </button>

      <div class="shelf">
        <button
          class="arrow-button"
          :disabled="recipeStartIndex === 0"
          @click="recipeStartIndex--"
        >
          &#10094;
        </button>

        <div class="shelf-items">
          <RecipeCard
            v-for="recipe in visibleRecipes"
            :key="recipe.id"
            :recipe="recipe"
            :unlocked="unlockedRecipeIds.includes(recipe.id)"
          />
        </div>

        <button
          class="arrow-button"
          :disabled="recipeStartIndex >= Math.max(0, recipesForDisplay.length - 7)"
          @click="recipeStartIndex = Math.min(recipeStartIndex + 1, recipesForDisplay.length - 5)"
        >
          &#10095;
        </button>
      </div>
    </section>

    <!-- Полка с зельями -->
    <section class="shelf-section">
      <h2>Моя коллекция</h2>

      <div class="shelf">
        <button
          class="arrow-button"
          :disabled="startIndex === 0"
          @click="startIndex--"
        >
          &#10094;
        </button>

        <!-- Перебираются 4 видимых зелья -->
        <!-- Если зелье выбрано - карточка получает класс is-selected -->
        <!-- click.stop - открывает карточку, не добавляя ее в слот -->
        <div class="shelf-items">
          <div
            v-for="potion in visiblePotions"
            :key="potion.tokenId"
            class="small-potion-card"
            :class="{ 'is-selected': isSelected(potion) }"
            @click="addPotion(potion)"
          >
            <button
              class="info-button"
              title="Информация о зелье"
              @click.stop="openInfo(potion)"
            >
              <img src="../assets/images/open.png" alt="Информация о зелье" />
            </button>

            <div class="potion-icon">
              <img
                v-if="getPotionImage(potion.colorId ?? potion.color)"
                :src="getPotionImage(potion.colorId ?? potion.color)"
                :alt="potion.name"
              />
            </div>
            <h3>{{ potion.name }}</h3>
            <span class="potion-rarity">{{ potion.rarity }}</span>
            <p>{{ potion.effect ?? potion.mainEffect }}</p>

            <span v-if="isSelected(potion)" class="selected-label">
              Выбрано
            </span>
            <span v-else class="select-label">
              Нажмите, чтобы выбрать
            </span>
          </div>
        </div>

        <button
          class="arrow-button"
          :disabled="startIndex >= Math.max(0, ownedPotions.length - 4)"
          @click="startIndex = Math.min(startIndex + 1, ownedPotions.length - 4)"
        >
          &#10095;
        </button>
      </div>
    </section>

    <!-- Алхимический стол -->
    <section class="mixing-section">
      <p class="section-description">
        Первое выбранное зелье станет доминирующим.
        Его свойства будут сильнее влиять на результат.
      </p>

      <div class="mixing-slots">
        <!-- Доминирующее зелье -->
        <div class="slot-column">

          <!-- Если слот занят, добавляется класс slot-filled -->
          <div
            class="mixing-slot"
            :class="{ 'slot-filled': selectedSlots[0] !== null }"
            @click="removePotion(0)"
          >
            <template v-if="selectedSlots[0] !== null">
              <PotionCard :potion="findPotion(selectedSlots[0])" />
              <span class="remove-hint">Нажмите, чтобы убрать</span>
            </template>

            <div v-else class="empty-slot">
              <span class="plus-icon">+</span>
              <p>Выберите доминирующее зелье</p>
            </div>
          </div>
        </div>

        <!-- Второе зелье -->
        <div class="slot-column">

          <div
            class="mixing-slot"
            :class="{ 'slot-filled': selectedSlots[1] !== null }"
            @click="removePotion(1)"
          >
            <template v-if="selectedSlots[1] !== null">
              <PotionCard :potion="findPotion(selectedSlots[1])" />
              <span class="remove-hint">Нажмите, чтобы убрать</span>
            </template>

            <div v-else class="empty-slot">
              <span class="plus-icon">+</span>
              <p>Выберите второе зелье</p>
            </div>
          </div>
        </div>

        <!-- Результат -->
        <div class="slot-column">

          <div class="mixing-slot result-slot">
            <template v-if="resultPotion">
              <PotionCard :potion="resultPotion" />
            </template>

            <div v-else class="empty-slot">
              <p>Здесь появится новое зелье</p>
            </div>
          </div>
        </div>
      </div>

      <p v-if="mixError" class="mix-error">
        {{ mixError }}
      </p>

      <button
        class="mix-button"
        :disabled="selectedSlots.some(id => id === null) || isMixing"
        @click="mixSelectedPotions"
      >
        Смешать зелья
      </button>
    </section>

    <!-- Окно с информацией о зелье -->
    <div
      v-if="infoPotion"
      class="modal-overlay"
      @click.self="closeInfo"
    >
      <div class="modal-window">
        <div class="modal-heading">
          <h2>Информация о зелье</h2>

          <button
            v-if="activeTask"
            class="check-task-button"
            @click="submitPotion"
          >
            Отправить на проверку
          </button>
        </div>

        <PotionCard :potion="infoPotion" />
      </div>
    </div>
  </main>
</template>

<script setup>
import { ref, computed, onMounted, onUnmounted } from 'vue'
import { connectWallet } from '../web3/contract'
import { potions, loadPotionsFromChain, breedPotionsOnChain } from '../stores/potions'
import PotionCard from '../components/PotionCard.vue'
import { getPotionImage } from '../utils/potionImages'
import { activeTask, completeTask, checkPotion, resetTasks } from '../stores/tasks'
import RecipeCard from '../components/RecipeCard.vue'
import { unlockedRecipeIds, unlockRecipe, resetRecipes, recipesForDisplay } from '../stores/recipes'
import { addExperience, addRecipeExperience, resetExperience } from '../stores/experience'
import '../assets/Alchemy.css'


  
// Адрес текущего кошелька MetaMask
const currentAddress = ref('')

  
// Стартовый индекс полки (начинается с первого зелья)
const startIndex = ref(0)

  
// Детали задания
const showTaskDetails = ref(false)


  
// Два зелья для скрещивания
const selectedSlots = ref([null, null])


const resultPotion = ref(null) // результат скрещивания

const mixError = ref('')
  
// Флаг ожидания транзакции в MetaMask
const isMixing = ref(false)

  
// Зелье, информация о котором открыта
const infoPotion = ref(null)


  
// Сообщение о результате проверки задания и его тип
const checkMessage = ref('')
const checkMessageType = ref('')


const recipeMessage = ref('')
let recipeMessageTimer = null


  
// Только зелья текущего кошелька !!!
const ownedPotions = computed(() => {
  if (!currentAddress.value) return []
  const addr = currentAddress.value.toLowerCase()
  return potions.value.filter(potion => (potion.owner || '').toLowerCase() === addr)
})

  
const visiblePotions = computed(() => {    // Сколько карточек показывать на полке

  return ownedPotions.value.slice(startIndex.value, startIndex.value + 4)
})


  
// Поиск зелья с указанным tokenId
function findPotion(tokenId) {
  return ownedPotions.value.find(potion => potion.tokenId === tokenId)
}

  

// Проверка владельца зелья
function isOwnerPotion(potion) {
  if (!potion || !currentAddress.value) return false
  return (potion.owner || '').toLowerCase() === currentAddress.value.toLowerCase()
}


  
// Проверка, выбрано ли зелье (есть ли оно среди выбранных)
function isSelected(potion) {
  return selectedSlots.value.includes(potion.tokenId)
}


  
// Добавление зелья в первый свободный слот
function addPotion(potion) {
  if (!isOwnerPotion(potion)) return
  if (isSelected(potion)) return

  // Поиск индекса первого пустого слота
  // Если оба заняты, вернет -1
  const emptyIndex = selectedSlots.value.findIndex(id => id === null)

  // Если пустой слот найден, id зелья помещается в этот слот
  if (emptyIndex !== -1) {
    selectedSlots.value[emptyIndex] = potion.tokenId
    mixError.value = ''
  }
}


function removePotion(index) {
  selectedSlots.value[index] = null
  mixError.value = ''
}


  
// Загрузка зелий текущего кошелька из блокчейна
async function reloadCollection() {
  const { address } = await connectWallet()
  currentAddress.value = address
  selectedSlots.value = [null, null]
  startIndex.value = 0
  await loadPotionsFromChain(address)
}


  

function resetTaskProgress() {
  if (confirm('Вы действительно хотите сбросить весь прогресс заданий?')) {
    resetTasks()

    checkMessage.value = ''
    checkMessageType.value = ''
    showTaskDetails.value = false
  }
}


// Смешивание выбранных зелий
async function mixSelectedPotions() {
  const firstPotion = findPotion(selectedSlots.value[0])
  const secondPotion = findPotion(selectedSlots.value[1])

  if (!firstPotion || !secondPotion) return
  if (!isOwnerPotion(firstPotion) || !isOwnerPotion(secondPotion)) return

  isMixing.value = true

  try {
    mixError.value = ''

    // Первое зелье автоматически становится доминирующим
    await breedPotionsOnChain({
      parentId1: firstPotion.tokenId,
      parentId2: secondPotion.tokenId,
      dominantId: firstPotion.tokenId
    })

    await reloadCollection()

    const newPotion = ownedPotions.value[0] || null

    
    
    resultPotion.value = newPotion

    // Открытие рецептов по новому эффекту и побочному эффекту
    const effectName = newPotion?.effect ?? newPotion?.mainEffect
    if (effectName) {
      const effectRecipe = unlockRecipe(effectName, 'effect')
      if (effectRecipe) {
        addRecipeExperience(effectRecipe.rank)
        showRecipeMessage(effectName)
      }
    }

    
    if (newPotion?.sideEffect) {
      const sideEffectRecipe = unlockRecipe(newPotion.sideEffect, 'sideEffect')
      if (sideEffectRecipe) {
        addRecipeExperience(sideEffectRecipe.rank)
        showRecipeMessage(newPotion.sideEffect)
      }
    }

    
    // Освобождение слотов для следующего смешивания
    selectedSlots.value = [null, null]

    // Полка начинается сначала чтобы был виден результат
    startIndex.value = 0

  // Отображение ошибки
  } 
  
  catch (error) {
    mixError.value = error.message || 'Не удалось смешать зелья.'
  }
  
  finally {
    isMixing.value = false
  }
  
}

// Открытие и закрытие окна информации
function openInfo(potion) {
  infoPotion.value = potion
}

function closeInfo() {
  infoPotion.value = null
}

// Отправка зелья на проверку задания
function submitPotion() {
  if (!activeTask.value || !infoPotion.value || !isOwnerPotion(infoPotion.value)) return

  const task = activeTask.value
  // Проверка зелья на соответствие заданию
  // result = success/failedRequirements
  const result = checkPotion(task, infoPotion.value)

  
  closeInfo()

  
  
  if (!result.success) {
    checkMessageType.value = 'error'
    checkMessage.value =
      `Задание не выполнено. Зелье не подходит по условиям.`

    return
  }

  
  // Завершение задания
  // Задание добавляется в выполненные
  // 
  completeTask(task.id)
  addExperience(task.experience)

  checkMessageType.value = 'success'
  checkMessage.value = `Задание выполнено.`
}


// Стартовый индекс полки рецептов
const recipeStartIndex = ref(0)

  

// Отображаются 7 рецептов (открытых и закрытых)
const visibleRecipes = computed(() => {
  return recipesForDisplay.value.slice(
    recipeStartIndex.value,
    recipeStartIndex.value + 7
  )
})

  

// Сброс прогресса рецептов
function resetRecipeProgress() {
  if (confirm('Вы действительно хотите сбросить все открытые рецепты?')) {
    resetRecipes()
  }
}


  

function resetExperienceProgress() {
  if (confirm('Вы действительно хотите сбросить очки опыта?')) {
    resetExperience()
  }
}


  
// Показ уведомления об открытии рецепта
function showRecipeMessage(recipeName) {
  recipeMessage.value = `Открыт новый рецепт: ${recipeName}`

  clearTimeout(recipeMessageTimer)

  recipeMessageTimer = setTimeout(() => {
    recipeMessage.value = ''
  }, 2000)
}

onMounted(() => {
  reloadCollection()
})

onUnmounted(() => {
  clearTimeout(recipeMessageTimer)
})
</script>
