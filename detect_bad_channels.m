function badChannels = detect_bad_channels(windowEEG)
    % Inicializar variables
    numChannels = size(windowEEG, 1);
    varValues = var(windowEEG, 0, 2); % Varianza de cada canal
    corrValues = zeros(numChannels, 1); % Correlación de cada canal con la media
    hurstValues = zeros(numChannels, 1); % Exponente de Hurst de cada canal

    corrMatrix = corrcoef(windowEEG');
    % Calcular métricas
    for ch = 1:numChannels
        % Correlación con la señal promedio
        corrValues(ch) = sum(corrMatrix(ch,:))/numChannels;
        
        % Cálculo del exponente de Hurst
        hurstValues(ch) = estimate_hurst_exponent(windowEEG(ch, :));
    end

    % Calcular Z-score de cada métrica
    zVar = (varValues - mean(varValues)) / std(varValues);
    zCorr = (corrValues - mean(corrValues)) / std(corrValues);
    zHurst = (hurstValues - mean(hurstValues)) / std(hurstValues);

    % Detectar canales corruptos
    badChannels = find(zVar > 3 | zCorr < -3 | abs(zHurst) > 3);
end