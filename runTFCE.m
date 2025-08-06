% GAZEFRIEND: TFCE Mixed-Design ANOVA Pipeline
% you need:
% 1. group_data = cell array of group data. Each cell has a 4D matrix of
% subjects x channel x times x conditions
% 2. labels_within = cell array of group data labels. Each cell has a 2D
% matrix of subjects x conditions
% 3. chanlocs = EEG.chanlocs structure
% =====================================================
clear all; clc
%% --- Step 1: Parameters ---
FJPlap = 0;
analysisType = 2;
n_permutations = 1000;
getChanlocs = 1;
badSubs{1} = [6 12 19 20 21 22];
badSubs{2} = [2 8 9 19 21 23];
badSubs{3} = [3 9 18 27];
allSubs = {32 32 30};
E = 0.5;  % TFCE extent
H = 2;    % TFCE height
dh = 0.1;
min_cluster_size = 10;
%% --- Step 2: Get data ---
if FJPlap
    addpath(genpath('/Users/fjparada/Documents/MATLAB/TFCE_v3June'))
    addpath(genpath('/Users/fjparada/Documents/MATLAB/TFCE_v3June/TFCE_functions'));
    mainFolder = '/Users/fjparada/Library/CloudStorage/GoogleDrive-francisco.parada@mail.udp.cl/Other computers/My Mac Pro/EEG_UDD/FONDECYT_ROSSI';
else
    mainFolder = '/Volumes/EEG_UDD/FONDECYT_ROSSI';
end
if analysisType == 1
    n_conditions = 1;
    n_groups = 3;
    expFolder = '61_epoched/GroupedData';        
    structNames={'EEG_A','EEG_E','EEG_S'};
    dataNames={'EEGAmigo','EEGExtrano','EEGSolo'};
elseif analysisType == 2
    n_conditions = 3;
    n_groups = 2;
    expFolder = '62_direction/GroupedData';    
    structNames={'EEG_A','EEG_E','EEG_S'};    
    dataNames={'EEG_Amigo','EEG_Extrano','EEG_Solo'};
else
    n_conditions = 2;
    n_groups = 3;
    expFolder = '63_task/GroupedData';    
    structNames={'EEG_A','EEG_E','EEG_S'};
    dataNames={'EEG_Amigo','EEG_Extrano','EEG_Solo'};
end

dataFolder = [mainFolder filesep expFolder];

structNames={'EEG_A','EEG_E','EEG_S'};
group_data={};

for nc = 1:n_conditions
    fprintf('Loading data from %s... ', dataNames{nc})
    tmp = [];
    % Load the group data from the specified folder
    tmpData = load(fullfile(dataFolder, [dataNames{nc},'.mat']));
    goodSubs = setdiff(1:allSubs{nc}, badSubs{nc});
    nSubjects = allSubs{nc};

    for si = 1:nSubjects 
        tmp(si,:,:) = squeeze(mean(tmpData.(structNames{nc})(si).data, 3));
    end

    group_data{nc}(:,:,:,n_groups,1) = tmp(goodSubs,:,:);

    % Create alternating labels: [1;2;1;2;...] for each subject
    nSubjects = size(tmp, 1);  % after assigning `tmp`
    
    fprintf('DONE!\n');
end

if getChanlocs
    chanlocs = tmpData.(structNames{nc})(1).chanlocs;
    timeVector = tmpData.(structNames{nc})(1).times;
end

%% --- Step 3: Run TFCE ANOVA ---
ANOVA_results = compute_TFCE_ANOVA(...
    group_data, chanlocs, E, H, dh, n_permutations);
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% --- Step 4: Run TFCE Pairwise contrasts ---
contrast_results = TFCE_pairwise_contrasts(...
    group_data, chanlocs, E, H, dh, n_permutations, min_cluster_size);
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% --- Preliminary Visual inspection ---
toPlot = ANOVA_results.p;
cLims = [0 1];
figure;
subplot(1,3,1);
try imagesc(timeVector,1:32,toPlot.within);end
xlim([-200 600]);clim(cLims)
colorbar;title('TFCE Within');
pColor = pval_colormap(1000);
colormap(flip(pColor));
colorbar;

subplot(1,3,2);
try imagesc(timeVector,1:32,toPlot.between);end
xlim([-200 600]);clim(cLims)
colorbar;title('TFCE Between');

subplot(1,3,3);
try imagesc(timeVector,1:32,toPlot.interaction);end
xlim([-200 600]);clim(cLims)
colorbar;title('TFCE Interaction');
% colormap(jet)

% --- Step 6: Report results ---
fprintf('Significant between-subject effects: %d\n', nnz(ANOVA_results.TFCE.between > 0));
fprintf('Significant within-subject effects: %d\n', nnz(ANOVA_results.TFCE.within > 0));
fprintf('Significant interaction effects: %d\n', nnz(ANOVA_results.TFCE.interaction > 0));