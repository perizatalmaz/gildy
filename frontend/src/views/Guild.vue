<template>
  <main class="guild-page">
    <section class="notice-board">
      <div class="placeholder-text">Доска заданий гильдии</div>

      <button type="button" @click="loadQuests">
        Обновить задания
      </button>

      <div class="create-quest-box">
        <input v-model="newTitle" placeholder="Название (латиницей)" />
        <input v-model="newEffect" placeholder="Эффект (например Warmth)" />
        <input v-model.number="newMinPower" type="number" placeholder="Мин. сила 20..90" />
        <input v-model.number="newRewardCurrency" type="number" placeholder="Награда валюта" />
        <input v-model.number="newRewardRep" type="number" placeholder="Награда репутация" />
        <button type="button" @click="createQuestOnChain">
          Создать квест (guild)
        </button>
      </div>

      <div class="tasks-grid">
        <div
          v-for="task in quests"
          :key="task.id"
          class="task-wrapper"
        >
          <button
            class="task-card"
            :disabled="!task.active"
            @click="selectedTask = task"
          >
            <span class="task-name">{{ task.title }}</span>

            <span class="task-reward">
              Вознаграждение: {{ task.rewardCurrency }}
            </span>

            <span class="task-experience">
              Очки опыта: {{ task.rewardReputation }}
            </span>

            <span v-if="activeTaskId === task.id" class="accepted-label">
              Задание выбрано
            </span>
            <span v-if="!task.active" class="completed-label">
              Неактивно
            </span>
          </button>
        </div>
      </div>
    </section>

    <div
      v-if="selectedTask"
      class="modal-overlay"
      @click.self="selectedTask = null"
    >
      <div class="task-modal">
        <h2>{{ selectedTask.title }}</h2>

        <p class="modal-description">
          Требуемый эффект: {{ selectedTask.requiredEffect }}, минимальная сила: {{ selectedTask.minPower }}.
        </p>

        <ul class="requirements">
          <li>Нужна репутация не ниже: {{ selectedTask.minReputation }}</li>
          <li>Зелье должно принадлежать текущему кошельку и не стоять на продаже</li>
        </ul>

        <select v-model="chosenPotionId">
          <option value="">Выберите зелье</option>
          <option v-for="p in ownedPotions" :key="p.tokenId" :value="p.tokenId">
            #{{ p.tokenId }} — {{ p.name }} ({{ p.effect }}, сила {{ p.power }})
          </option>
        </select>

        <p v-if="questError" class="error-message">{{ questError }}</p>

        <div class="modal-footer">
          <div class="modal-rewards">
            <span class="modal-reward">
              Вознаграждение: {{ selectedTask.rewardCurrency }}
            </span>

            <span class="modal-experience">
              Очки опыта: {{ selectedTask.rewardReputation }}
            </span>
          </div>

          <button
            class="accept-button"
            :disabled="activeTaskId !== null && activeTaskId !== selectedTask.id"
            @click="acceptTask(selectedTask)"
          >
            {{
              activeTaskId === selectedTask.id
                ? 'Уже выбрано'
                : activeTaskId !== null
                  ? 'Сначала завершите текущее задание'
                  : 'Принять задание'
            }}
          </button>

          <button
            class="accept-button"
            :disabled="chosenPotionId === ''"
            @click="completeSelectedQuest"
          >
            Сдать задание
          </button>
        </div>
      </div>
    </div>
  </main>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import { connectWallet } from '../web3/contract'
import { potions, loadPotionsFromChain } from '../stores/potions'
import { activeTaskId, selectTask } from '../stores/tasks'
import '../assets/Guild.css'

const currentAddress = ref('')
const quests = ref([])
const selectedTask = ref(null)
const chosenPotionId = ref('')
const questError = ref('')

const newTitle = ref('First Order')
const newEffect = ref('Warmth')
const newMinPower = ref(40)
const newRewardCurrency = ref(150)
const newRewardRep = ref(10)

  
// Только зелья текущего кошелька !!!
const ownedPotions = computed(() => {
  if (!currentAddress.value) return []
  const addr = currentAddress.value.toLowerCase()
  return potions.value.filter(p => (p.owner || '').toLowerCase() === addr)
})

async function loadQuests() {
  const { contract, address } = await connectWallet()
  currentAddress.value = address
  const total = Number(await contract.totalQuests())
  const list = []

  for (let i = 0; i < total; i++) {
    const q = await contract.quests(i)
    list.push({
      id: i,
      title: q.title,
      requiredEffect: q.requiredEffect,
      minPower: Number(q.minPower),
      minReputation: Number(q.minReputation),
      rewardCurrency: Number(q.rewardCurrency),
      rewardReputation: Number(q.rewardReputation),
      active: q.active
    })
  }

  quests.value = list
}

async function createQuestOnChain() {
  questError.value = ''
  const { contract } = await connectWallet()
  const tx = await contract.createQuest(
    newTitle.value,
    newEffect.value,
    newMinPower.value,
    0,
    newRewardCurrency.value,
    newRewardRep.value
  )
  await tx.wait()
  await loadQuests()
}

function acceptTask(task) {
  if (activeTaskId.value !== null) return
  selectTask(task.id)
}

async function completeSelectedQuest() {
  if (!selectedTask.value || chosenPotionId.value === '') return

  questError.value = ''
  const chosenId = Number(chosenPotionId.value)
  if (!ownedPotions.value.some(p => Number(p.tokenId) === chosenId)) {
    questError.value = 'Зелье принадлежит другому кошельку.'
    return
  }

  const { contract, address } = await connectWallet()
  currentAddress.value = address

  const ownerOnChain = await contract.potionToOwner(chosenId)
  if (ownerOnChain.toLowerCase() !== address.toLowerCase()) {
    questError.value = 'В блокчейне владелец этого зелья другой адрес.'
    return
  }

  const tx = await contract.completeQuest(selectedTask.value.id, chosenId)
  await tx.wait()

  selectedTask.value = null
  chosenPotionId.value = ''
  await loadPotionsFromChain(address)
  await loadQuests()
}

onMounted(async () => {
  const { address } = await connectWallet()
  currentAddress.value = address
  await loadPotionsFromChain(address)
  await loadQuests()
})
</script>
