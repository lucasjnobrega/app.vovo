<!DOCTYPE html>
<html lang="pt-BR">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Chamada de Vídeo Fácil</title>
    <!-- Tailwind CSS para um design limpo e responsivo -->
    <script src="https://cdn.tailwindcss.com"></script>
    <!-- Biblioteca PeerJS para simplificar a comunicação WebRTC (vídeo) -->
    <script src="https://unpkg.com/peerjs@1.5.2/dist/peerjs.min.js"></script>
    <style>
        /* Estilos personalizados para garantir a legibilidade e facilidade de uso */
        body {
            font-family: 'Inter', sans-serif;
            -webkit-tap-highlight-color: transparent; /* Remove o destaque azul ao tocar em botões em dispositivos móveis */
        }
        /* Garante que o vídeo ocupe o espaço disponível, mantendo a proporção */
        video {
            width: 100%;
            height: 100%;
            object-fit: cover;
            border-radius: 1rem;
        }
        /* Estilo para o vídeo local (câmera do usuário) no canto */
        #local-video-container {
            position: absolute;
            bottom: 2rem;
            right: 2rem;
            width: 25%;
            max-width: 200px;
            height: auto;
            border: 4px solid white;
            border-radius: 1rem;
            box-shadow: 0 4px 15px rgba(0,0,0,0.2);
            z-index: 10;
        }
    </style>
    <!-- Importa a fonte Inter do Google Fonts -->
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;700&display=swap" rel="stylesheet">
</head>
<body class="bg-gray-100 flex items-center justify-center min-h-screen">

    <div class="w-full max-w-4xl mx-auto p-4 md:p-6">

        <!-- Tela Principal: Lista de Contatos -->
        <div id="main-screen">
            <header class="text-center mb-8">
                <h1 class="text-4xl md:text-5xl font-bold text-gray-800">Chamada de Vídeo</h1>
                <p class="text-lg text-gray-600 mt-2">Toque na foto de quem você quer ligar</p>
            </header>

            <!-- Grade de Contatos -->
            <div id="contacts-grid" class="grid grid-cols-2 md:grid-cols-3 gap-4 md:gap-6">
                <!-- Os contatos serão inseridos aqui pelo JavaScript -->
            </div>

            <!-- ID do Usuário para Conexão -->
            <div class="mt-8 text-center bg-gray-200 p-4 rounded-lg">
                <p class="text-gray-700">Seu código de conexão é:</p>
                <p id="my-id" class="font-bold text-xl text-gray-900 break-words">Conectando...</p>
            </div>
        </div>

        <!-- Tela de Chamada: Vídeos e Botão de Desligar -->
        <div id="call-screen" class="hidden">
            <!-- Container para os vídeos -->
            <div class="relative bg-black rounded-2xl shadow-2xl overflow-hidden" style="aspect-ratio: 16 / 9;">
                <!-- Vídeo da outra pessoa (remoto) -->
                <div id="remote-video-container" class="w-full h-full"></div>
                <!-- Vídeo do próprio usuário (local) -->
                <div id="local-video-container"></div>
            </div>

            <!-- Botão para encerrar a chamada -->
            <div class="mt-6 flex justify-center">
                <button id="end-call-btn" class="bg-red-600 hover:bg-red-700 text-white font-bold py-4 px-8 rounded-full text-2xl shadow-lg transition-transform transform hover:scale-105 flex items-center gap-3">
                    <svg xmlns="http://www.w3.org/2000/svg" width="28" height="28" fill="currentColor" class="bi bi-telephone-x-fill" viewBox="0 0 16 16">
                      <path fill-rule="evenodd" d="M1.885.511a1.745 1.745 0 0 1 2.61.163L6.29 2.98c.329.423.445.974.28 1.465l-2.135 2.136a11.942 11.942 0 0 0 6.012 6.012l2.136-2.135a1.745 1.745 0 0 1 1.465.28l2.296 1.745a1.745 1.745 0 0 1 .163 2.611l-1.034 1.034c-.74.74-1.846 1.065-2.877.702a18.634 18.634 0 0 1-7.01-4.42 18.634 18.634 0 0 1-4.42-7.009c-.362-1.03-.037-2.137.703-2.877L1.885.511zm10.762.17a.5.5 0 0 0-.708 0L8 4.293 4.854 1.146a.5.5 0 1 0-.708.708L7.293 5 4.146 8.146a.5.5 0 1 0 .708.708L8 5.707l3.146 3.147a.5.5 0 0 0 .708-.708L8.707 5l3.147-3.146a.5.5 0 0 0 0-.708z"/>
                    </svg>
                    Desligar
                </button>
            </div>
        </div>

    </div>

    <script>
        // --- CONFIGURAÇÃO ---
        const contacts = [
            {
                name: 'Edvaldo',
                peerId: 'edvaldo-filho-video',
                photoUrl: 'https://placehold.co/200x200/E2E8F0/4A5568?text=Edvaldo'
            },
            {
                name: 'Lucas',
                peerId: 'lucas-neto-video',
                photoUrl: 'https://placehold.co/200x200/D4F1F4/189AB4?text=Lucas'
            },
            {
                name: 'Joseane',
                peerId: 'joseane-nora-video',
                photoUrl: 'https://placehold.co/200x200/FEE2E2/B91C1C?text=Joseane'
            },
        ];

        // --- Elementos da UI ---
        const mainScreen = document.getElementById('main-screen');
        const callScreen = document.getElementById('call-screen');
        const contactsGrid = document.getElementById('contacts-grid');
        const myIdElement = document.getElementById('my-id');
        const localVideoContainer = document.getElementById('local-video-container');
        const remoteVideoContainer = document.getElementById('remote-video-container');
        const endCallBtn = document.getElementById('end-call-btn');

        // --- Variáveis de Estado ---
        let peer;
        let localStream;
        let currentCall;
        let reconnectAttempt = 0;
        let reconnectTimer;

        // --- Lógica de Reconexão ---
        function scheduleReconnect() {
            if (reconnectTimer) return; // Evita agendar múltiplas reconexões

            const delay = Math.min(30000, 2000 * Math.pow(2, reconnectAttempt));
            reconnectAttempt++;
            
            console.log(`Conexão perdida. Tentando reconectar em ${delay / 1000} segundos...`);
            myIdElement.textContent = `Conexão perdida. Tentando novamente...`;

            reconnectTimer = setTimeout(() => {
                console.log(`Tentativa de reconexão #${reconnectAttempt}`);
                if (peer) peer.destroy(); // Garante que a instância antiga seja destruída
                initializePeer();
                reconnectTimer = null; // Limpa o timer após a tentativa
            }, delay);
        }

        // --- Lógica Principal do PeerJS ---
        function initializePeer() {
            let savedId = localStorage.getItem('my-peer-id');
            if (!savedId) {
                savedId = 'usuario-' + Math.random().toString(36).substr(2, 6);
                localStorage.setItem('my-peer-id', savedId);
            }
            
            myIdElement.textContent = 'Conectando...';
            if (peer && !peer.destroyed) peer.destroy(); // Destroi instância anterior se existir

            peer = new Peer(savedId, {
                host: 'peerjs.com',
                path: '/peerjs',
                secure: true,
                port: 443,
                // Configuração de debug para mais informações no console
                // 0: Desabilitado, 1: Erros, 2: Avisos, 3: Tudo
                debug: 2 
            });

            peer.on('open', id => {
                console.log('Conexão estabelecida com sucesso. ID:', id);
                myIdElement.textContent = id;
                reconnectAttempt = 0; // Reseta a contagem de tentativas
                if (reconnectTimer) {
                    clearTimeout(reconnectTimer); // Cancela qualquer reconexão agendada
                    reconnectTimer = null;
                }
            });

            peer.on('disconnected', () => {
                console.warn('Desconectado do servidor PeerJS. Agendando reconexão.');
                scheduleReconnect();
            });

            peer.on('error', err => {
                console.error('Ocorreu um erro no PeerJS:', err.type);
                // Apenas tenta reconectar em erros de rede, não em erros de configuração
                if (['network', 'server-error', 'socket-error', 'socket-closed', 'unavailable-id'].includes(err.type)) {
                    scheduleReconnect();
                }
            });

            peer.on('call', call => {
                console.log('Recebendo chamada de', call.peer);
                answerCall(call);
            });
        }

        // --- Funções de Mídia e UI ---
        async function getMedia() {
            try {
                localStream = await navigator.mediaDevices.getUserMedia({ video: true, audio: true });
                const localVideo = document.createElement('video');
                localVideo.srcObject = localStream;
                localVideo.muted = true;
                localVideo.play();
                localVideoContainer.innerHTML = '';
                localVideoContainer.appendChild(localVideo);
            } catch (err) {
                console.error('Falha ao obter mídia:', err);
                alert('Não foi possível acessar sua câmera e microfone. Por favor, verifique as permissões do navegador.');
            }
        }

        function displayContacts() {
            contactsGrid.innerHTML = '';
            contacts.forEach(contact => {
                const contactCard = document.createElement('div');
                contactCard.className = 'bg-white p-4 rounded-2xl shadow-md text-center cursor-pointer transition-transform transform hover:scale-105';
                contactCard.innerHTML = `
                    <img src="${contact.photoUrl}" onerror="this.onerror=null;this.src='https://placehold.co/200x200/E2E8F0/4A5568?text=Foto';" alt="Foto de ${contact.name}" class="w-24 h-24 md:w-32 md:h-32 mx-auto rounded-full object-cover mb-4 border-4 border-gray-200">
                    <p class="text-xl md:text-2xl font-semibold text-gray-800">${contact.name}</p>
                `;
                contactCard.onclick = () => makeCall(contact.peerId);
                contactsGrid.appendChild(contactCard);
            });
        }
        
        // --- Lógica de Chamada ---
        function makeCall(contactPeerId) {
            if (!localStream) {
                alert('Sua câmera não está pronta. Tente novamente em um instante.');
                return;
            }
            if (!peer || peer.disconnected) {
                alert('A conexão não está ativa. Por favor, aguarde a reconexão.');
                return;
            }
            console.log('Ligando para', contactPeerId);
            const call = peer.call(contactPeerId, localStream);
            setupCall(call);
        }

        function answerCall(call) {
             if (!localStream) {
                setTimeout(() => answerCall(call), 1000);
                return;
            }
            call.answer(localStream);
            setupCall(call);
        }

        function setupCall(call) {
            currentCall = call;
            call.on('stream', remoteStream => {
                console.log('Recebendo stream de vídeo remoto.');
                const remoteVideo = document.createElement('video');
                remoteVideo.srcObject = remoteStream;
                remoteVideo.play();
                remoteVideoContainer.innerHTML = '';
                remoteVideoContainer.appendChild(remoteVideo);
            });
            
            call.on('close', () => {
                console.log('A chamada foi encerrada pelo outro usuário.');
                endCall();
            });

            call.on('error', (err) => {
                console.error('Erro na chamada:', err);
                endCall();
            });

            mainScreen.classList.add('hidden');
            callScreen.classList.remove('hidden');
        }

        function endCall() {
            if (currentCall) {
                currentCall.close();
                currentCall = null;
            }
            remoteVideoContainer.innerHTML = '';
            callScreen.classList.add('hidden');
            mainScreen.classList.remove('hidden');
        }

        endCallBtn.onclick = endCall;

        // --- INICIALIZAÇÃO DO APLICATIVO ---
        async function startApp() {
            displayContacts();
            initializePeer();
            await getMedia();
        }

        window.onload = startApp;
    </script>
</body>
</html>
