clear all; close all; clc;

%% DATI
N_bit  = 5e6;
L      = 2;                 % numero di rami di diversità (REPLICHE)
SNR_dB = -20:2:50;          % SNR medio per ramo, in dB

BER_AWGN  = zeros(size(SNR_dB));
BER_nodiv = zeros(size(SNR_dB));
BER_SC    = zeros(size(SNR_dB));
BER_MRC   = zeros(size(SNR_dB));
BER_EGC   = zeros(size(SNR_dB));
BER_DF   = zeros(size(SNR_dB));

%% Sorgente
rng(1);
bit_sequenza = randi([0 1], 1, N_bit);

%% PAM Binario (mappatura antipodale)
simboli = 2 * bit_sequenza - 1;

%% SWEEP SULL'SNR
for i = 1:length(SNR_dB)
    SNR   = 10^(SNR_dB(i) / 10);
    sigma = sqrt(1 / (2*SNR));

    % Fading indipendente su L rami: matrice L x N_bit
    E = exprnd(1, [L, N_bit]);      % energia aleatoria esponenziale (media 1)
    a = sqrt(E);                    % ampiezza di fading
    rumore = sigma .* randn(L, N_bit);

    % Segnali ricevuti sui L rami (simboli viene espanso sulle righe)
    r = a .* simboli + rumore;

    %% --- Solo AWGN ---
    r_AWGN   = simboli + rumore(1, :);
    bit_AWGN = r_AWGN > 0;

    %% --- Nessuna diversità: si usa solo il ramo 1 ---
    bit_nodiv = r(1,:) > 0;

    %% --- Selection Combining: si sceglie il ramo con ampiezza (SNR) massima ---
    % per ogni bit ricevuto devo scegliere la replica migliore 
    % (ovvero la riga con SNR istantaneo più alto)
    % SNR più alto in questo caso significa il valore a più grande

    % trovo la replica con SNR più alto
    [~, replica] = max(a, [], 1);
    % passiamo da (riga, colonna) ad indici lineari
    indici_lineari = sub2ind(size(r), replica, 1:N_bit);
    % ora possiamo estrarre i valori effettivi da r sfruttando il Selection Combining
    r_SC = r(indici_lineari);

    bit_SC = r_SC > 0;


    %% --- Maximal Ratio Combining: somma pesata ---
    % invece di sfruttare una sola delle repliche le sommiamo tutte
    % pesandole in base alle ampiezze di fading

    matrice_pesata = a .* r;

    r_MRC = sum(matrice_pesata, 1);

    bit_MRC = r_MRC > 0;

    %% --- Equal Gain Combining: somma con pesi unitari ---
    % una versione semplificata di MRC dove i pesi sono tutti impostati ad 1
    r_EGC = sum(r, 1);

    bit_EGC = r_EGC > 0;

    %% Decision Fusion
    % ogni singolo ramo prende la propria decisione binaria indipendentemente
    % dagli altri, e il ricevitore centrale sceglie il bit che ha ottenuto più voti

    % Decido se il bit è 0 o 1 su tutti i rami
    bit_rami = r > 0;

    % Conta esattamente quanti rami hanno votato 1 per ciascun bit. 
    % Se questo conteggio supera la metà del numero di rami (L / 2), vince 1; altrimenti vince 0
    bit_MAJ = sum(bit_rami, 1) > (L / 2);

    %% BER simulato
    BER_AWGN(i)  = sum(bit_sequenza ~= bit_AWGN) / N_bit;
    BER_nodiv(i) = sum(bit_sequenza ~= bit_nodiv) / N_bit;
    BER_SC(i)    = sum(bit_sequenza ~= bit_SC)    / N_bit;
    BER_MRC(i)   = sum(bit_sequenza ~= bit_MRC)   / N_bit;
    BER_EGC(i)   = sum(bit_sequenza ~= bit_EGC)   / N_bit;
    BER_DF(i) = sum(bit_sequenza ~= bit_MAJ) / N_bit;

    fprintf("SNR_dB = %3d | AWGN = %.3e | noDiv = %.3e | DF = %.3e | SC = %.3e | EGC = %.3e | MRC = %.3e\n", ...
        SNR_dB(i), BER_AWGN(i), BER_nodiv(i), BER_DF(i), BER_SC(i), BER_EGC(i), BER_MRC(i));
end

%% Grafico
figure;
semilogy(SNR_dB, BER_AWGN,  'c-', ...
         SNR_dB, BER_nodiv, 'k-',  ...
         SNR_dB, BER_DF,    'm--',  ...
         SNR_dB, BER_SC,    'b-',  ...
         SNR_dB, BER_EGC,   'g-',  ...
         SNR_dB, BER_MRC,   'r-',  ...
         'LineWidth', 1.5);
grid on;
xlabel('SNR medio per ramo (dB)');
ylabel('BER');
legend('Solo AWGN', 'Nessuna diversità', 'Decision Fusion', 'SC', 'EGC', 'MRC', ...
       'Location', 'southwest');
title(sprintf('PAM binario con fading: confronto tecniche di diversità (L = %d)', L));
ylim([1e-5 1]);