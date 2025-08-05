eegOri = EEG(:,1:100000);
eegClean = preprocess_BCI_online(eegOri, interferencias, pos_electrodos, srate, [low_cutoff, high_cutoff]);
eegRec = reconstruct_signal_from_cell(eegClean);
eegRec = padarray(eegRec,[0 length(eegOri) - length(eegRec)], 0, 'pos');

% Channel selection
% 1. Primary motor areas:
% C3: Left hemisphere primary motor area. 13
% C4: Right hemisphere primary motor area. 50
% Cz: Midline, often used as a general sensorimotor reference. 48
% 2. Related (adjacent) regions:
% CP3 and CP4: Parietal regions posterior to the motor area, important for sensory integration. 18 and 55
% FC3 and FC4: Frontocentral regions anterior to the motor areas, related to movement planning. 10 and 45
% 3. Other optional regions:
% Fz: To capture activity in areas related to motor planning on the midline. 38
% Pz: Sensorimotor activity in the central parietal region. 31

% BDD1 channels
chanSelec = [13, 50, 48, 18, 55, 10, 45, 38, 31];
indPos = chanSelec;
intSelec = 65:68;
datos = eeg.imagery_right;
srate = eeg.srate; % Sampling frequency (Hz)

% BDD2 channels
% chanSelec = [15, 17, 16, 20, 23,  9, 12,  6, 26];
% indPos = [13, 50, 48, 18, 55, 10, 45, 38, 31];
% intSelec = [13, 19, 33, 34, 35];
% datos = DSamp.EEGdata;
% srate = DSamp.fs; % Sampling frequency (Hz)


EEG = datos(chanSelec,:); % EEG signal
EInterferencias = datos(intSelec,:);
pos_electrodos = eeg.psenloc(indPos,:)';

low_cutoff = 8;        % Lower filter cutoff (Hz)
high_cutoff = 30;      % Upper filter cutoff (Hz)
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
    titles = ["Original EEG","Preprocessed EEG","Interferences"];
    figure;
    layout = tiledlayout('vertical');
    title(layout, titles(z))
    % Select a channel or iterate through each channel and create a subplot
    for ch = 3
        nexttile; % Select the next cell in the layout
        plot(t, data{1}(ch, :)); % Plot the current channel
        hold on
        xline(t(find(eeg.imagery_event(1:100000))))
        ylabel("Channel " + num2str(ch));
        grid on; % Enable grid
    end
end