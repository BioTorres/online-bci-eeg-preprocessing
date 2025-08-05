function cleanEEG = preprocess_BCI_online(eeg, interferencias, pos_electrodos, fs, fc, sVentana)
%PREPROCESS BCI-Motor Imagery in real time
% eeg: matriz de canales x muestras con información sobre los canales del eeg a aplicar en el BCI
% interferencias: matriz de canales de interf x muestras con medidas de fuentes artefactales
% pos_electrodos: matriz de canales x 3 con posición de electrodos en el espacio tridimensional
% fs = 512: frecuencia de muestreo de las señales
% fc = [8, 30]: rango de frecuencias de análisis en el paradigma BCI. Default: ritmo sensorimotor
% sVentana = 2: tamaño de la ventana de análisis en segundos

arguments
    eeg 
    interferencias 
    pos_electrodos
    fs = 512
    fc = []
    sVentana = 2
end

EEG = eeg;
EInterferencias = interferencias;
srate = fs;

% Crear el filtro pasobanda
nyquist = srate / 2; % Frecuencia de Nyquist
[z,p,k] = butter(4, [1, 45]/nyquist, "bandpass");
[sos_banda,g_banda] = zp2sos(z,p,k);

if ~isempty(fc)
    low_cutoff = fc(1);        % Límite inferior del filtro (Hz)
    high_cutoff = fc(2);      % Límite superior del filtro (Hz)
    % Crear el filtro pasobanda restrictivo al ancho de banda asociado al paradigma
    [z,p,k] = butter(4, [low_cutoff, high_cutoff] / nyquist, 'bandpass'); % Filtro de 4º orden
    [sos_pdigma,g_pdigma] = zp2sos(z,p,k);
else
    low_cutoff = 1;
    high_cutoff = 45;
end

% Preparamos ventana para aplicar a la señal: SIMULACIÓN TIEMPO REAL
longVentana = sVentana * srate; %Ventana de 2 segundos
overlap = longVentana/2; %solapamiento del 50%

% Creamos celda para incorporar ventanas preprocesadas
[nchannels, totalSamples] = size(EEG);
cleanEEG = cell(floor((totalSamples - longVentana)/(longVentana - overlap)) + 1, 1);
% Crear vector de tiempo
%t = (0:totalSamples - 1) / srate; % Vector de tiempo correspondiente a la señal

n = 0;
for x = 1:(longVentana - overlap):(totalSamples - longVentana + 1)
    % contador
    n = n + 1
    % Selección de la ventana
    ventana = x : x + longVentana - 1;
    senal = EEG(:, ventana);

    % Selección de vector de tiempo y de frecuencias
    %instante = t(ventana);
    freqs = linspace(0, srate, longVentana + 1);
    freqs = freqs(1:(length(freqs) - 1)/2);

    % Enventanado de señal de interferencias
    interf = EInterferencias(:,ventana);

    % Filtrado paso-alto del eeg: eliminación de ruido de alta 
    senal = filtfilt(sos_banda,g_banda, senal')';

    % Función de eliminación de canales corruptos
    badChannels = detect_bad_channels(senal);
    if ~isempty(badChannels)
        % Seleccionamos los no-corruptos
        goodChannels = setdiff(nchannels,badChannels);
        senal_sin_Corruptos = senal(goodChannels, :); % Interpola canales corruptos
        % Calculamos transformación de spline de electrodos --> desde el sistema de referencia
        % sin los electrodos artefactados a uno nuevo interpolado
        W = sphericalSplineInterpolate(pos_electrodos(:,goodChannels),pos_electrodos);
        % W(nCanalesTotal x nCanalesBuenos) * dataBuena(nCanalesBuenos x nMuestras) =
        % dataTransformada(nCanales x nMuestras)
        senal = W * senal_sin_Corruptos; % Interpolación
    end

    % Common Average Reference: tomamos como referencia la media de todos los electrodos
    % para cada instante de tiempo
    meanSignal = mean(senal, 1);
    senal = senal - meanSignal; % restamos esta referencia a la señal
    
    if ~isempty(fc)
        % Filtrado paso banda restrictivo al paradigma:
        % eliminamos EOG, EMG (mandíbula), movimientos de cabeza
        senal = filtfilt(sos_pdigma, g_pdigma, senal')';
    
        % Filtrado para simular mejor las componentes artefactales
        interf = filtfilt(sos_pdigma, g_pdigma, interf')';
    end

    % Algoritmo ICA
    [icasig, mixingMatrix, separatingMatrix] = fastica(senal,'numOfIC',10,'verbose','off');
    % Componentes espectrales
    icafreq = abs(fft(icasig',length(icasig)))';
    icafreq = icafreq(:,1:length(icafreq)/2);

    % Métricas para evaluar componentes: eliminar artefactados
    r = abs(corr(interf',icasig')); % Matriz de correlaciones (interferencias x ICs)
    corrArtMax = max(r,[],1); % Calculamos correlación artefactal máxima para cada componente
    curtosisValues = kurtosis(icasig'); % Curtosis por si hay algun popoff que queda
    % por si hay ruido blanco
    slopeFB = mean(diff(icafreq(:,freqs >= low_cutoff & freqs <= high_cutoff),1,2),2);
    medianGradient = median(diff(icasig,1,2),2); % ruido

    % zScore de 4 parámetros se tienen en cuenta para caracterizar componente como artefacto
    zCorrArt = (corrArtMax - mean(corrArtMax)) / std(corrArtMax);
    zCur = (curtosisValues - mean(curtosisValues)) / std(curtosisValues);
    zSlope = (slopeFB - mean(slopeFB)) / std(slopeFB);
    zGrad = (medianGradient - mean(medianGradient)) / std(medianGradient);

    % Detectar canales corruptos
    artifactComponents = find(zCorrArt > 1.5 | zCur > 3 | zSlope' > 3 | zGrad' > 3);
    % Selección de los no-corruptos
    good_Components = setdiff(1:size(icasig,1),artifactComponents);

    % recomponemos la señal con las componentes no artefactadas
    % Utilizamos matriz de fusión sin las componentes artefactales
    recomposicionSenal = mixingMatrix(:,good_Components) * icasig(good_Components,:);

    % Fin del preprocesado
    cleanEEG{n} = recomposicionSenal;
end
end