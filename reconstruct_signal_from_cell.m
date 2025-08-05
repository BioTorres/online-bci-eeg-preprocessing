function combinedSignal = reconstruct_signal_from_cell(windows)
    % Parámetros iniciales
    numWindows = length(windows);
    [numChannels, windowSize] = size(windows{1});
    overlapSize = windowSize/2;
    stepSize = windowSize - overlapSize; % Desplazamiento entre ventanas
    
    % Calcula la longitud total de la señal
    totalSamples = stepSize * (numWindows - 1) + windowSize;
    combinedSignal = zeros(numChannels, totalSamples);
    
    % Reconstrucción
    for w = 1:numWindows
        % Índices de inicio y fin de la ventana en la señal combinada
        startIdx = (w-1) * stepSize + 1;
        endIdx = startIdx + windowSize - 1;
        
        % Agregar ventana a la señal combinada
        combinedSignal(:, startIdx:endIdx) = combinedSignal(:, startIdx:endIdx) + windows{w};
        
        % Promediar solapamiento
        if w > 1
            overlapRange = startIdx:(startIdx + overlapSize - 1);
            combinedSignal(:, overlapRange) = combinedSignal(:, overlapRange) / 2;
        end
    end
end