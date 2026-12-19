import { io } from 'socket.io-client'
const url = process.argv[2] ?? 'http://127.0.0.1:3001'
const socket = io(url, { reconnection: false, timeout: 8000 })
const timer = setTimeout(() => { console.error('TIMEOUT WebSocket'); socket.close(); process.exit(1) }, 10000)
socket.on('server:ready', data => {
  console.log('Socket.IO OK:', data.message)
  clearTimeout(timer)
  socket.close()
  process.exit(0)
})
socket.on('connect_error', err => {console.error('ERRO:', err.message); clearTimeout(timer);socket.close();process.exit(1)})
