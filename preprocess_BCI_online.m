
function cleanEEG = preprocess_BCI_online(eeg, interferencias, pos_electrodos, fs, fc, sVentana)
% PREPROCESS BCI-Motor Imagery in real time
% eeg: channels x samples matrix with EEG channels to be used in the BCI
% interferencias: channels x samples matrix with artifact source measurements
% pos_electrodos: channels x 3 matrix with electrode positions in 3D space
% fs = 512: sampling frequency of the signals
% fc = [8, 30]: frequency range for BCI analysis. Default: sensorimotor rhythm
% sVentana = 2: analysis window size in seconds

arguments
    eeg 
    interferencias 
    pos_electrodos
    fs = 512
    fc = []
    sVentana = 2
end

overlap = longVentana/2; %solapamiento del 50%
EEG = eeg;
EInterferencias = interferencias;
srate = fs;

% Create bandpass filter
nyquist = srate / 2; % Nyquist frequency
[z,p,k] = butter(4, [1, 45]/nyquist, "bandpass");
[sos_banda,g_banda] = zp2sos(z,p,k);

if ~isempty(fc)
    low_cutoff = fc(1);        % Lower filter cutoff (Hz)
    high_cutoff = fc(2);      % Upper filter cutoff (Hz)
    % Create a bandpass filter restricted to the paradigm's bandwidth
    [z,p,k] = butter(4, [low_cutoff, high_cutoff] / nyquist, 'bandpass'); % 4th order filter
    [sos_pdigma,g_pdigma] = zp2sos(z,p,k);
else
    low_cutoff = 1;
    high_cutoff = 45;
end

% Prepare window for real-time signal processing simulation
longVentana = sVentana * srate; % 2-second window
overlap = longVentana/2; % 50% overlap

% Create cell array to store preprocessed windows
[nchannels, totalSamples] = size(EEG);
cleanEEG = cell(floor((totalSamples - longVentana)/(longVentana - overlap)) + 1, 1);
% Create time vector
%t = (0:totalSamples - 1) / srate; % Time vector for the signal

n = 0;
for x = 1:(longVentana - overlap):(totalSamples - longVentana + 1)
    % Counter
    n = n + 1;
    % Window selection
    ventana = x : x + longVentana - 1;
    senal = EEG(:, ventana);

    % Frequency vector selection
    %instante = t(ventana);
    freqs = linspace(0, srate, longVentana + 1);
    freqs = freqs(1:(length(freqs) - 1)/2);

    % Windowing of interference signal
    interf = EInterferencias(:,ventana);

    % High-pass filtering of EEG: removal of high-frequency noise
    senal = filtfilt(sos_banda,g_banda, senal')';

    % Bad channel removal function
    badChannels = detect_bad_channels(senal);
    if ~isempty(badChannels)
        % Select non-corrupted channels
        goodChannels = setdiff(nchannels,badChannels);
        senal_sin_Corruptos = senal(goodChannels, :); % Interpolate bad channels
        % Calculate spline transformation of electrodes --> from the reference system
        % without artifacted electrodes to a new interpolated one
        W = sphericalSplineInterpolate(pos_electrodos(:,goodChannels),pos_electrodos);
        % W(nTotalChannels x nGoodChannels) * goodData(nGoodChannels x nSamples) =
        % transformedData(nChannels x nSamples)
        senal = W * senal_sin_Corruptos; % Interpolation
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