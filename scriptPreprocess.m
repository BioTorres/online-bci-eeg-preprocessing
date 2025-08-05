% Selección de canales
% 1. Áreas motoras primarias:
% C3: Área motora primaria del hemisferio izquierdo. 13
% C4: Área motora primaria del hemisferio derecho. 50
% Cz: Línea media, a menudo utilizada como referencia sensoriomotora general. 48
% 2. Regiones relacionadas (adyacentes):
% CP3 y CP4: Regiones parietales posteriores al área motora, importantes para integrar la
% información sensorial. 18 y 55
% FC3 y FC4: Regiones frontocentrales anteriores a las áreas motoras, relacionadas con la  
% planificación del movimiento. 10 y 45
% 3. Otras regiones opcionales:
% Fz: Para capturar actividad en áreas relacionadas con la planificación motora 
% en la línea media. 38
% Pz: Actividad sensoriomotora relacionada en la región central parietal. 31

%canales BDD1 
chanSelec = [13, 50, 48, 18, 55, 10, 45, 38, 31];
indPos = chanSelec;
intSelec = 65:68;
datos = eeg.imagery_right;
srate = eeg.srate;% Frecuencia de muestreo (Hz)

%canales BDD2 
% chanSelec = [15, 17, 16, 20, 23,  9, 12,  6, 26];
% indPos = [13, 50, 48, 18, 55, 10, 45, 38, 31];
% intSelec = [13, 19, 33, 34, 35];
% datos = DSamp.EEGdata;
% srate = DSamp.fs;% Frecuencia de muestreo (Hz)


EEG = datos(chanSelec,:); % Señal EEG
EInterferencias = datos(intSelec,:);
pos_electrodos = eeg.psenloc(indPos,:)';

low_cutoff = 8;        % Límite inferior del filtro (Hz)
high_cutoff = 30;      % Límite superior del filtro (Hz)
eegOri = EEG(:,1:100000);
interferencias = EInterferencias(:,1:100000);
t = (0:length(eegOri) - 1) / srate;

eegClean = preprocess_BCI_online(eegOri, interferencias, pos_electrodos, srate, [low_cutoff, high_cutoff]);
eegRec = reconstruct_signal_from_cell(eegClean);
eegRec = padarray(eegRec,[0 length(eegOri) - length(eegRec)], 0, 'pos');
%%
z=0;
for data = {eegOri eegRec interferencias}
    z=z+1;
    numChannels = size(data{1},1);
    titulo = ["EEG original","EEG preprocesado","Interferencias"];
    figure;
    layout = tiledlayout('vertical');
    title(layout, titulo(z))
    % Seleccionar un canal o iterar por cada canal y crear un subplot
    for ch = 3
        nexttile; % Seleccionar la siguiente celda del layout
        plot(t, data{1}(ch, :)); % Graficar el canal actual
        hold on
        xline(t(find(eeg.imagery_event(1:100000))))
        ylabel("Canal " + num2str(ch));
        grid on; % Activar cuadrícula
    end
end