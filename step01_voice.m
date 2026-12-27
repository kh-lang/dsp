%% 1. "music" 音乐，"aishell" 普通话，"demo" 示例，"record" 录音，"mine" 选择 WAV
source = "music";
playAudio = usejava('desktop');
if source == "music"
    file = fullfile(fileparts(mfilename('fullpath')),'audio','music.wav');
elseif source == "aishell"
    % AISHELL-1 普通话录音，取自 WeNet 测试样本
    % https://github.com/wenet-e2e/wenet/blob/main/test/resources/aishell-BAC009S0724W0121.wav
    file = fullfile(fileparts(mfilename('fullpath')),'audio','aishell-BAC009S0724W0121.wav');
elseif source == "demo"
    file = fullfile(matlabroot,'toolbox','dsp','dsp','samples','speech_dft.wav');
elseif source == "record"
    mic = audiorecorder(16000,16,1);
    input('准备好后按回车，开始录制 7 秒语音。','s');
    disp('正在录音……');
    recordblocking(mic,7);
    samples = getaudiodata(mic);
    assert(any(samples),'录音全是静音，请检查麦克风输入。');
    if max(abs(samples)) >= 0.999
        warning('录音可能削波，请降低麦克风增益或稍微离远一点。');
    end
    file = fullfile(fileparts(mfilename('fullpath')), ...
        ['voice_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS')) '.wav']);
    audiowrite(file,samples,16000);
    fprintf('录音已保存到 %s\n',file);
else
    [name, folder] = uigetfile('*.wav','选择音频文件');
    if isequal(name,0), return; end
    file = fullfile(folder,name);
end
[raw, Fs] = audioread(file);
x = mean(raw,2);                    % 多声道取平均，保留原始幅值
N = length(x);
assert(N > 1 && any(x),'录音过短或全是静音，请更换文件');
t = (0:N-1)'/Fs;                    % 采样点编号转换为秒
fprintf('Fs = %d Hz, N = %d, T = %.3f s, Fs/2 = %g Hz\n',Fs,N,N/Fs,Fs/2);
if playAudio
    sound(raw,Fs);                  % 播放保留立体声，分析使用单声道
end

%% 2. 单边幅度谱
X = fft(x);
k = (0:floor(N/2))';
f = k*Fs/N;                         % 每个频率格相隔 Fs/N Hz
A = abs(X(k+1))/N;                  % MATLAB 下标从 1 开始
inside = k > 0 & k < N/2;
A(inside) = 2*A(inside);            % 合并正负频率，直流和奈奎斯特点除外

% 统计能量时先平方，再把负频率的贡献合并进来
E = abs(X(k+1)).^2;
E(inside) = 2*E(inside);
for cutoff = [1000 3400 4000]
    if cutoff <= Fs/2
        fprintf('0-%d Hz 能量占比 = %.2f%%\n',cutoff,100*sum(E(f<=cutoff))/sum(E));
    end
end

%% 3. 对照两张图。试着把 fMax 改为 4000，再只运行这一节
fMax = Fs/2;
figure(1); clf
tiledlayout(2,1);
nexttile
plot(t,x); grid on
xlabel('时间 (s)'); ylabel('幅值'); title('原始音频的时域波形')
nexttile
plot(f,A); grid on
xlim([0 min(fMax,Fs/2)])
xlabel('频率 (Hz)'); ylabel('幅值'); title('原始音频的单边幅度谱')
