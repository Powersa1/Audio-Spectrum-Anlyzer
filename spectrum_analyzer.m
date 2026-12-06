clear;
clc;
close all;

%% AUDIO FILE

filename = 'Insert File Address';

[x, Fs] = audioread(filename);

mono = mean(x, 2);

%% FFT SETTINGS

N = 4096;
hop = 1024;

window = 0.5 - 0.5*cos(2*pi*(0:N-1)'/(N-1));

f = (0:N/2)' * Fs/N;

% Smoothing (0 = none, 1 = maximum)
alpha = 0.20;

freqPoints = [20 50 100 200 500 1000 ...
              2000 3000 4000 5000 8000 10000 20000];

correction = [-30 -25 -20 -12 -5 0 ...
               7 10 10 7 0 0 0];

weight = interp1(log10(freqPoints), correction, ...
                 log10(max(f,20)), 'linear', 'extrap');

weight = weight(:);
%% INITIALIZE GRAPH

figure;

h1 = semilogx(f, zeros(size(f)), ...
    'Color',[0.2 0.5 1], 'LineWidth',1);

hold on;

h2 = semilogx(f, zeros(size(f)), ...
    'Color',[0.2 0.9 0.4], 'LineWidth',1.5);

xlim([20 min(20000,Fs/2)]);
ylim([-100 0]);

xticks([20 50 100 200 500 1000 ...
        2000 5000 10000 20000]);

xtickformat('%.0f');

xlabel('Frequency (Hz)');
ylabel('Level (dB)');

title('Real-Time Tonal Balance Analyzer');

legend('Original FFT (dBFS)', 'Corrected Spectrum');

grid on;

%% AUDIO PLAYBACK

player = audioplayer(x, Fs);

smoothed = [];

play(player);

%% REAL-TIME ANALYSIS

while isplaying(player) && isgraphics(h1)

    i = max(1, get(player,'CurrentSample'));

    if i + N - 1 > length(mono)
        break;
    end

    % Extract samples
    segment = mono(i:i+N-1);

    % Apply Hann window
    segment = segment .* window;

    % Perform FFT
    X = fft(segment);

    % Original magnitude calculation
    mag = abs(X(1:N/2+1))/sum(window);
    mag(2:end-1) = 2*mag(2:end-1);

    % Original unmodified spectrum
    dB = 20*log10(mag + eps);

    % Apply frequency correction
    corrected = dB + weight;

    % Light temporal smoothing of corrected spectrum
    if isempty(smoothed)
        smoothed = corrected;
    else
        smoothed = alpha*smoothed ...
                 + (1-alpha)*corrected;
    end

    % Update both graphs simultaneously
    set(h1,'YData',dB);
    set(h2,'YData',smoothed);

    drawnow;

    pause(hop/Fs);

end

stop(player);