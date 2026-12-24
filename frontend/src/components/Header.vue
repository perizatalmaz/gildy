<template>
  <header class="main-header">
    <div class="header-container">

      <!-- Логотип -->
      <router-link to="/" class="logo">
        <span class="logo-text">Alchemy-guild</span>
      </router-link>

      <!-- Для авторизованных пользователей меню игрока -->
      <template v-if="currentUser">
        <nav class="main-nav">
          <router-link to="/profile" class="nav-link">
            Коллекция
          </router-link>

          <router-link to="/alchemy" class="nav-link">
            Алхимический стол
          </router-link>

          <router-link to="/guild" class="nav-link">
            Гильдия
          </router-link>

          <router-link to="/marketplace" class="nav-link">
            Маркетплейс
          </router-link>
        </nav>

        <div class="wallet-box">
          <button type="button" class="nav-link" @click="handleConnectWallet">
            {{ walletAddress ? `${walletAddress.slice(0, 6)}...${walletAddress.slice(-4)}` : 'Подключить MetaMask' }}
          </button>
          <span v-if="potionCount !== null" class="wallet-status">
            Зелий всего {{ potionCount }}
          </span>
        </div>

        <div class="user-menu">
          <button class="user-button" @click="toggleMenu">
            <span class="user-avatar">{{ currentUser[0].toUpperCase() }}</span>
          </button>

          <div v-if="showMenu" class="dropdown-menu">
            <div class="user-info">
              <div class="user-name">{{ currentUser }}</div>
              <div class="user-rank">{{ rank }}</div>
              <div class="user-xp">Очки опыта: {{ experience }} xp</div>
            </div>

            <div class="dropdown-divider"></div>

            <button class="logout-button" @click="handleLogout">
              Выйти
            </button>
          </div>
        </div>
      </template>

      <!-- Для неавторизованных кнопку выхода просто -->
      <router-link v-else to="/login" class="login-link">
        Войти
      </router-link>

    </div>
  </header>
</template>

<script setup>
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { currentUser, logout } from '../stores/auth'
import { experience, rank } from '../stores/experience'
import { connectWallet } from '../web3/contract'
import '../assets/Header.css'

const showMenu = ref(false)
const router = useRouter()
const walletAddress = ref('')
const potionCount = ref(null)

// Переключение меню
const toggleMenu = () => {
  showMenu.value = !showMenu.value
}

const handleConnectWallet = async () => {
  const { address, contract } = await connectWallet()
  walletAddress.value = address
  const total = await contract.totalPotions()
  potionCount.value = total.toString()
}

const handleLogout = () => {
  showMenu.value = false
  logout()
  router.push('/')
}
</script>
