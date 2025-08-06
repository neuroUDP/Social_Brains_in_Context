clear FRO_config
clear all
close all hidden
close all force
clc
FJPlap=0;
FRO_config
reLoad=0;
doProcess=0;
doASR=0;
doEpoch=0;
combineERPdata=1;
doERPplot=0;
if ~exist('ALLEEG','var')
    eeglab;close all;
end
% % force MATLAB to open all MEX files
% % in the terminal type
% sudo xattr -r -d com.apple.quarantine '/Users/fjparada/Documents/MATLAB/eeglab2022.1 2'
% figure; topoplot([],EEG.chanlocs, 'style', 'blank',  'electrodes', 'labelpoint', 'chaninfo', EEG.chaninfo);
%% Converto to .SET
if reLoad
    if FJPlap==1
        root=pwd;
        EEGLABRoot=[root filesep 'eeglab_updated'];
        dataRoot=pwd;
        webData='/Users/fjparada/Library/CloudStorage/GoogleDrive-francisco.parada@mail.udp.cl/.shortcut-targets-by-id/1POLJ9JwFZizh2NdOwYuCu2UOVtvwhujv/DATA_Rossi';
    else
        EEGLABRoot=[root filesep 'eeglab'];
        root='/Users/fjparada/Documents/MATLAB/DATA';
        root='/Volumes/EEG_UDD';
        dataRoot=[root filesep 'FONDECYT_Rossi'];
        webData='/Users/fjparada/Library/CloudStorage/GoogleDrive-francisco.parada@mail.udp.cl/.shortcut-targets-by-id/1POLJ9JwFZizh2NdOwYuCu2UOVtvwhujv/DATA_Rossi';
    end
    rawDataFolder=webData;
    targetFolder=[dataRoot,filesep,'2_raw-EEGLAB'];
    SCRIPTSroot=dataRoot;
    addpath(EEGLABRoot);
    constantTask=88243; %guesstimated task duration
    eeglab;close all;
    fprintf('adding MATLAB paths and creating configuration structure...');
    chanName='ANT32.loc';
    tmp=dir(fullfile(rawDataFolder));
    participants=[];
    inx=1;
    for pId=1:size(tmp,1)
        if tmp(pId).name(1)=='.'
            continue
        else
            participants(inx).name=tmp(pId).name;
            participants(inx).folder=tmp(pId).folder;
            participants(inx).date=tmp(pId).date;
            inx=inx+1;
        end
    end

    folderName=participants(1).folder;
    files2load=dir(fullfile(folderName,filesep,'*.cnt'));
    for fIx=196:size(files2load,1)
        [EEGOUT, command]=pop_loadeep_v4([files2load(fIx).folder,filesep,files2load(fIx).name]);
        EEGOUT.setname=files2load(fIx).name;
        EEGOUT.filepath=files2load(fIx).folder;
        EEGOUT.ECG=EEGOUT.data(33,:);
        EEGOUT=pop_select(EEGOUT,'channel',{'Fp1','Fpz','Fp2','F7','F3',...
            'Fz','F4','F8','FC5','FC1','FC2','FC6','M1','T7','C3','Cz',...
            'C4','T8','M2','CP5','CP1','CP2','CP6','P7','P3','Pz','P4',...
            'P8','POz','O1','Oz','O2'});
        EEGOUT=pop_chanedit(EEGOUT,'load',{[dataRoot,filesep,chanName],'filetype','autodetect'});
        START=[];
        for ix=1:2
            tgEv={'0, 98' '0, 99'};
            % there are 4 98's and it is currently cutting just the last one
            % therefore we only have just 1 block find the first 98,
            % cut for processing. Do re-processing find each 98, cut to get each block
            for i=1:size(EEGOUT.event,2)
                try
                    thisEv=EEGOUT.event(i).type(1:5);
                    thisOne=strcmp(tgEv{ix},thisEv);
                    if thisOne==1
                        START(ix)=i;
                        break
                    end
                catch ME
                    thisEv=EEGOUT.event(i).type(1:size(EEGOUT.event(i).type,2))
                    if thisEv=='0000'
                        fprintf('Participant %s, data file %d may be corrupted. Skipping...\n',...
                            files2load(fIx).name,fIx)
                        START=[];
                        break
                    end
                end
            end
            try
                if isempty(START)
                    tgEv={'3001, 98' '3001, 99'};
                    for i=1:size(EEGOUT.event,2)
                        thisEv=EEGOUT.event(i).type(1:8);
                        thisOne=strcmp(tgEv{ix},thisEv);
                        if thisOne==1
                            START(ix)=i;
                            break
                        end
                    end
                elseif size(START,2)==1
                    tgEv={'3001, 98' '3001, 99'};
                    for i=1:size(EEGOUT.event,2)
                        thisEv=EEGOUT.event(i).type(1:8);
                        thisOne=strcmp(tgEv{ix},thisEv);
                        if thisOne==1
                            START(ix)=i;
                            break
                        end
                    end
                end
            catch ME
                if thisEv=='0000'
                    fprintf('Participant %s, data file %d may be corrupted. Skipping...\n',...
                        files2load(fIx).name,fIx)
                    START=[];
                    break
                end
            end
        end
        if isempty(START)
            fprintf('Participant %s, data file %d may be corrupted. Skipping...\n',...
                files2load(fIx).name,fIx)
            continue
        elseif size(START,2)==1
            EEGOUT=pop_select(EEGOUT,'point',...
                [EEGOUT.event(START(1)).latency:EEGOUT.event(START(1)).latency+constantTask]);
            %% FIX!!!!
            EEGOUT=pop_chanedit(EEGOUT,'load',{'FONDECYT_ROSSI/ANT32.loc','filetype','autodetect'});
            EEGOUT=pop_saveset(EEGOUT,'filename',files2load(fIx).name,'filepath',targetFolder);
        else
            % EEGOUT.event(START).type;
            % EEGOUT.event(START).latency;
            EEGOUT=pop_select(EEGOUT,'point',...
                [EEGOUT.event(START(1)).latency:EEGOUT.event(START(2)).latency]);
            %% ADD CHANNEL FIX HERE!!
            EEGOUT=pop_saveset(EEGOUT,'filename',files2load(fIx).name,'filepath',targetFolder);
        end
    end
end
%% Run cleaning procedures
if doProcess
    FRO_EEG_processing;
end
%% Run ASR
if doASR
    root='/Volumes/EEG_UDD';
    dataRoot=[root filesep 'FONDECYT_ROSSI'];
    dataFolder=[dataRoot,filesep,'5_single-subject-EEG-analysis'];
    participants=[];
    tmp=dir(fullfile(dataFolder));
    inx=1;
    for pId=1:size(tmp,1)
        if tmp(pId).name(1)=='.'
            return
        else
            participants(inx).name=tmp(pId).name;
            participants(inx).folder=tmp(pId).folder;
            participants(inx).date=tmp(pId).date;
            inx=inx+1;
        end
    end
    for pIx=1:size(participants,2)
        if participants(pIx).name(1)~='D'
            return
        end
        folderName=[participants(pIx).folder,filesep,participants(pIx).name];
        files2load=dir(fullfile(folderName,filesep,'*_cleaned_with_ICA.set'));
        for fIx=1:size(files2load,1)
            file2Do=[dataRoot,filesep,'6_ICA+ASR',filesep,[files2load(1).name(1:end-20),'ICA_ASR.set']];
            if exist(file2Do)~=2
                EEGOUT=pop_loadset([files2load(fIx).folder,filesep,files2load(fIx).name]);
                EEGOUT=pop_clean_rawdata(EEGOUT,'FlatlineCriterion','off','ChannelCriterion','off',...
                    'LineNoiseCriterion','off','Highpass','off','BurstCriterion',20,...
                    'WindowCriterion',0.25,'BurstRejection','off','Distance','Euclidian',...
                    'WindowCriterionTolerances',[-Inf 7]);
                if ~exist([dataRoot,filesep,'6_ICA+ASR']);mkdir([dataRoot,filesep,'6_ICA+ASR']);end
                pop_saveset(EEGOUT,'filename',[files2load(1).name(1:end-20),'ICA_ASR'],'filepath',[dataRoot,filesep,'6_ICA+ASR']);
            end
        end
    end
end
%% Epoch
if doEpoch
    for epType=2 %1=all epochs (all faces all tasks together); 2=gaze direction (away vs direct, all tasks) 3=task (social vs non-social)
        epochLength=[-1 1];
        if FJPlap
            root='/Users/fjparada/Library/CloudStorage/GoogleDrive-francisco.parada@mail.udp.cl/Other computers/My Mac Pro/EEG_UDD';
        else
            root='/Volumes/EEG_UDD';
        end
        dataRoot=[root filesep 'FONDECYT_ROSSI'];
        dataFolder=[dataRoot,filesep,'5_single-subject-EEG-analysis']; %use AMICA
        dataFolder=[dataRoot,filesep,'6_ICA+ASR']; %use AMICA+ASR
        
        dataFolder = [dataRoot,filesep,'63_task'];
        fileExt='_cleaned_with_ICA.set';        
        fileExt='_ICA_ASR.set';        
        if epType==1
            condNames={'All_Gazes'};
            saveFolder=[dataRoot,filesep,'61_epoched'];
            theseCodes1{1}={'0, 12.00000000000000###TaskEventsStream'  ...
                '0, 13.00000000000000###TaskEventsStream' '0, 14.00000000000000###TaskEventsStream'  ...
                '0, 15.00000000000000###TaskEventsStream'  '0, 16.00000000000000###TaskEventsStream'  ...
                '0, 17.00000000000000###TaskEventsStream'  '0, 18.00000000000000###TaskEventsStream'  ...
                '0, 19.00000000000000###TaskEventsStream'  '0, 20.00000000000000###TaskEventsStream'  ...
                '0, 21.00000000000000###TaskEventsStream' '0, 22.00000000000000###TaskEventsStream' ...
                '0, 23.00000000000000###TaskEventsStream'  '0, 24.00000000000000###TaskEventsStream'  ...
                '0, 25.00000000000000###TaskEventsStream'  '0, 26.00000000000000###TaskEventsStream'  ...
                '0, 27.00000000000000###TaskEventsStream'  '0, 28.00000000000000###TaskEventsStream'  ...
                '0, 29.00000000000000###TaskEventsStream'  '0, 30.00000000000000###TaskEventsStream'  ...
                '0, 31.00000000000000###TaskEventsStream'  '0, 32.00000000000000###TaskEventsStream'  };
            theseCodes2{1}={'3001, 12.00000000000000###TaskEventsStream'  ...
                '3001, 13.00000000000000###TaskEventsStream' '3001, 14.00000000000000###TaskEventsStream' ...
                '3001, 15.00000000000000###TaskEventsStream' '3001, 16.00000000000000###TaskEventsStream' ...
                '3001, 17.00000000000000###TaskEventsStream' '3001, 18.00000000000000###TaskEventsStream' ...
                '3001, 19.00000000000000###TaskEventsStream' '3001, 20.00000000000000###TaskEventsStream'  ...
                '3001, 21.00000000000000###TaskEventsStream' '3001, 22.00000000000000###TaskEventsStream'  ...
                '3001, 23.00000000000000###TaskEventsStream' '3001, 24.00000000000000###TaskEventsStream'  ...
                '3001, 25.00000000000000###TaskEventsStream' '3001, 26.00000000000000###TaskEventsStream'  ...
                '3001, 27.00000000000000###TaskEventsStream' '3001, 28.00000000000000###TaskEventsStream' ...
                '3001, 29.00000000000000###TaskEventsStream' '3001, 30.00000000000000###TaskEventsStream'  ...
                '3001, 31.00000000000000###TaskEventsStream' '3001, 32.00000000000000###TaskEventsStream'  };
        elseif epType==2
            condNames={'AvertedGaze';'DirectedGaze'};
            saveFolder=[dataRoot,filesep,'62_direction'];
            % CENTER Gazes
            theseCodes1{1}={'0, 12.00000000000000###TaskEventsStream'  ... center
                '0, 15.00000000000000###TaskEventsStream'  ... center
                '0, 18.00000000000000###TaskEventsStream'  ... center
                '0, 21.00000000000000###TaskEventsStream' ... center
                '0, 24.00000000000000###TaskEventsStream'  ... center
                '0, 27.00000000000000###TaskEventsStream'  ... center
                '0, 30.00000000000000###TaskEventsStream'  ... center
                };
            theseCodes2{1}={'3001, 12.00000000000000###TaskEventsStream'  ...
                '3001, 15.00000000000000###TaskEventsStream'  ...
                '3001, 18.00000000000000###TaskEventsStream'  ...
                '3001, 21.00000000000000###TaskEventsStream'  ...
                '3001, 24.00000000000000###TaskEventsStream'  ...
                '3001, 27.00000000000000###TaskEventsStream'  ...
                '3001, 30.00000000000000###TaskEventsStream'  ...
                };
            % LEFT Gazes
            theseCodes1{2}={'0, 13.00000000000000###TaskEventsStream' ... left
                '0, 16.00000000000000###TaskEventsStream'  ... left
                '0, 19.00000000000000###TaskEventsStream' ... left
                '0, 22.00000000000000###TaskEventsStream' ... left
                '0, 25.00000000000000###TaskEventsStream' ... left
                '0, 28.00000000000000###TaskEventsStream'  ... left
                '0, 31.00000000000000###TaskEventsStream' }; %left
            theseCodes2{2}={'3001, 13.00000000000000###TaskEventsStream' ...
                '3001, 16.00000000000000###TaskEventsStream'  ...
                '3001, 19.00000000000000###TaskEventsStream' ...
                '3001, 22.00000000000000###TaskEventsStream' ...
                '3001, 25.00000000000000###TaskEventsStream' ...
                '3001, 28.00000000000000###TaskEventsStream'  ...
                '3001, 31.00000000000000###TaskEventsStream' };
            % RIGHT Gazes
            theseCodes1{3}={ ...
                '0, 14.00000000000000###TaskEventsStream'  ... right
                '0, 17.00000000000000###TaskEventsStream'  ... right
                '0, 20.00000000000000###TaskEventsStream'  ... right
                '0, 23.00000000000000###TaskEventsStream' ... right
                '0, 26.00000000000000###TaskEventsStream'  ... right
                '0, 29.00000000000000###TaskEventsStream'  ... right
                '0, 32.00000000000000###TaskEventsStream'  }; % right
            theseCodes2{3}={ ...
                '3001, 14.00000000000000###TaskEventsStream'  ...
                '3001, 17.00000000000000###TaskEventsStream'  ...
                '3001, 20.00000000000000###TaskEventsStream'  ...
                '3001, 23.00000000000000###TaskEventsStream'  ...
                '3001, 26.00000000000000###TaskEventsStream'  ...
                '3001, 29.00000000000000###TaskEventsStream'  ...
                '3001, 32.00000000000000###TaskEventsStream'  ...
                };
        elseif epType==3
            condNames={'SocialTask';'NonSocialTask'};
            saveFolder=[dataRoot,filesep,'63_task'];
            theseCodes1{1}={'0, 12.00000000000000###TaskEventsStream'  ...
                '0, 13.00000000000000###TaskEventsStream' '0, 14.00000000000000###TaskEventsStream'  ...
                '0, 15.00000000000000###TaskEventsStream'  '0, 16.00000000000000###TaskEventsStream'  ...
                '0, 17.00000000000000###TaskEventsStream'  '0, 18.00000000000000###TaskEventsStream'  ...
                '0, 19.00000000000000###TaskEventsStream'  '0, 20.00000000000000###TaskEventsStream'  ...
                '0, 21.00000000000000###TaskEventsStream' '0, 22.00000000000000###TaskEventsStream' ...
                '0, 23.00000000000000###TaskEventsStream'  '0, 24.00000000000000###TaskEventsStream'  ...
                '0, 25.00000000000000###TaskEventsStream'  '0, 26.00000000000000###TaskEventsStream'  ...
                '0, 27.00000000000000###TaskEventsStream'  '0, 28.00000000000000###TaskEventsStream'  ...
                '0, 29.00000000000000###TaskEventsStream'  '0, 30.00000000000000###TaskEventsStream'  ...
                '0, 31.00000000000000###TaskEventsStream'  '0, 32.00000000000000###TaskEventsStream'  };
            theseCodes2{1}={'3001, 12.00000000000000###TaskEventsStream'  ...
                '3001, 13.00000000000000###TaskEventsStream' '3001, 14.00000000000000###TaskEventsStream' ...
                '3001, 15.00000000000000###TaskEventsStream' '3001, 16.00000000000000###TaskEventsStream' ...
                '3001, 17.00000000000000###TaskEventsStream' '3001, 18.00000000000000###TaskEventsStream' ...
                '3001, 19.00000000000000###TaskEventsStream' '3001, 20.00000000000000###TaskEventsStream'  ...
                '3001, 21.00000000000000###TaskEventsStream' '3001, 22.00000000000000###TaskEventsStream'  ...
                '3001, 23.00000000000000###TaskEventsStream' '3001, 24.00000000000000###TaskEventsStream'  ...
                '3001, 25.00000000000000###TaskEventsStream' '3001, 26.00000000000000###TaskEventsStream'  ...
                '3001, 27.00000000000000###TaskEventsStream' '3001, 28.00000000000000###TaskEventsStream' ...
                '3001, 29.00000000000000###TaskEventsStream' '3001, 30.00000000000000###TaskEventsStream'  ...
                '3001, 31.00000000000000###TaskEventsStream' '3001, 32.00000000000000###TaskEventsStream'  };
        end
        if ~exist(saveFolder);mkdir(saveFolder);end
        participants=[];
        tmp=dir(fullfile(dataFolder,'*.set'));
        inx=1;
        for pId=1:size(tmp,1)
            if tmp(pId).name(1)=='.'
                continue
            else
                participants(inx).name=tmp(pId).name;
                participants(inx).folder=tmp(pId).folder;
                participants(inx).date=tmp(pId).date;
                inx=inx+1;
            end
        end
        errorLog=[];
        cnt=1;
        for pIx=1:size(participants,2)
            if participants(pIx).name(1)~='D'
                continue
            else
                thisFile=[participants(pIx).folder,filesep,participants(pIx).name];

                for cIdx=1:size(condNames,1)
                    try
                        saveName=[participants(pIx).name(1:end-4),'_',condNames{cIdx},'.set'];
                        % saveName=[participants(pIx).name(1:12),'_',condNames{cIdx},'.set'];
                    catch ME
                        saveName=[participants(pIx).name(1:end-4),'_',condNames{cIdx},'.set'];
                    end
                    thisFile=[participants(pIx).folder,filesep,participants(pIx).name];
                    EEG=pop_loadset(thisFile);
                    try
                        EEG=pop_epoch(EEG,theseCodes1{cIdx},...
                            epochLength,'newname',saveName,'epochinfo','yes');
                    catch ME
                        try 
                            EEG=pop_epoch(EEG,theseCodes2{cIdx},...
                                epochLength,'newname',saveName,'epochinfo','yes');
                        catch MEE
                            sprintf('File %s is corrupted. Epoch manually.',EEG.setname)
                            errorLog{cnt}=EEG.setname;
                            cnt=cnt+1;                            
                        end
                    end
                    if ndims(EEG.data)==2
                        continue
                    else
                        try
                            EEG=pop_rmbase(EEG,[-150 0],[]);
                            EEG=pop_eegfiltnew(EEG,'locutoff',1,'hicutoff',35,'plotfreqz',0);
                            EEG=pop_saveset(EEG,'filename',saveName,'filepath',saveFolder);
                        catch ME
                            sprintf('File %s is corrupted. Epoch manually.',EEG.setname)
                            errorLog{cnt}=EEG.setname;
                            cnt=cnt+1;
                        end
                    end
                end
            end
        end
    end
end
%% Combine Data into Context-dependent Matrices
if combineERPdata
    for epType=2 %1=all epochs (all faces all tasks together); 2=gaze direction (away vs direct, all tasks) 3=task (social vs non-social)
        if FJPlap
            root='/Users/fjparada/Library/CloudStorage/GoogleDrive-francisco.parada@mail.udp.cl/Other computers/My Mac Pro/EEG_UDD';
        else
            root='/Volumes/EEG_UDD';
        end
        dataRoot=[root filesep 'FONDECYT_ROSSI'];
        if epType==1
            dataFolder=[dataRoot,filesep,'61_epoched'];
            condNames={'All_Gazes'};
        elseif epType==2
            dataFolder=[dataRoot,filesep,'62_direction'];
            condNames={'AvertedGaze';'DirectedGaze'};
        elseif epType==3
            dataFolder=[dataRoot,filesep,'63_task'];
            condNames={'SocialTask';'NonSocialTask'};
        end
        targetFolder=[dataFolder,filesep,'GroupedData'];
        if ~exist(targetFolder);mkdir(targetFolder);end
        participants=[];
        tmp=dir(fullfile([dataFolder,filesep,'*.set']));
        inx=1;
        for pId=1:size(tmp,1)
            if tmp(pId).name(1)=='.'
                continue
            else
                participants(inx).name=tmp(pId).name;
                participants(inx).folder=tmp(pId).folder;
                participants(inx).date=tmp(pId).date;
                inx=inx+1;
            end
        end
        cntA=1;cntE=1;cntS=1;cntH=1;
        clear EEG_A EEG_E EEG_S EEG_H
        for pIx=1:size(participants,2)
            if participants(pIx).name(1)~='D'
                continue
            else
                thisFile=[dataFolder,filesep,participants(pIx).name];
                thisContext=participants(pIx).name(8); %hardcoded to get it right
                thisCond=participants(pIx).name(10:end-4); %hardcoded to get it right
                if thisContext=='A'
                    EEG_A(cntA)=pop_loadset(thisFile);
                    cntA=cntA+1;
                elseif thisContext=='E'
                    EEG_E(cntE)=pop_loadset(thisFile);
                    cntE=cntE+1;
                elseif thisContext=='S'
                    EEG_S(cntS)=pop_loadset(thisFile);
                    cntS=cntS+1;
                elseif thisContext=='H'
                    EEG_H(cntH)=pop_loadset(thisFile);
                    cntH=cntH+1;
                end
            end
        end
        save([targetFolder,filesep,'EEG_Amigo.mat'],'EEG_A','-v7.3');
        save([targetFolder,filesep,'EEG_Extrano.mat'],'EEG_E','-v7.3');
        save([targetFolder,filesep,'EEG_Solo.mat'],'EEG_S','-v7.3');
        save([targetFolder,filesep,'EEG_Hyperscaning.mat'],'EEG_H','-v7.3');
    end
end
%% do plots
if doERPplot
    for epType=2 %1=all epochs (all faces all tasks together); 2=gaze direction (away vs direct, all tasks) 3=task (social vs non-social)
        fig=figure;
        nBoot=10;
        pAlpha=0.05;                
        ch=32;
        spSize=[2 8];        
        fprintf('Plotting')
        if epType==1
            dataFolder=[dataRoot,filesep,'61_epoched'];
            condNames={'All_Gazes'};
            figName='ep1_All_Gazes_plot';
        elseif epType==2
            dataFolder=[dataRoot,filesep,'62_direction'];
            condNames={'AvertedGaze';'DirectedGaze'};
            figName='ep2_Averted_Direct_plot';
        elseif epType==3
            dataFolder=[dataRoot,filesep,'63_task'];
            condNames={'SocialTask';'NonSocialTask'};
            figName='ep3_Social_not_plot';
        end
        targetFolder=[dataFolder,filesep,'GroupedData'];
        pos=spSize(2)+1;
        for di=1:3
            fprintf('.')
            if di==1
                load([targetFolder,filesep,'EEG_Amigo.mat']);        
                EEG=EEG_A;
            elseif di==2
                load([targetFolder,filesep,'EEG_Extrano.mat']);        
                EEG=EEG_E;
            elseif di==3
                load([targetFolder,filesep,'EEG_Solo.mat']);        
                EEG=EEG_S;
            elseif di==4
                load([targetFolder,filesep,'EEG_Hyperscaning.mat']);
                EEG=EEG_H;
            end
            thisDat=[];
            theseData=[];
            EST=[];ci=[];p=[];
            if epType==1
                legends={'Amigo','','Extraño','','Solo','','Hyperscanning'};
                plotLabs={'Amigo','Extraño','Solo','Hyperscanning'};
                colors=lines(4);
                for i=1:size(EEG,2)
                    thisDat{i}=EEG(i).data;
                end
                theseData{1}=concatdata(thisDat);
                [EST,ci,p]=limo_pbci(theseData,nBoot,pAlpha);

                subplot(spSize(1),spSize(2),[1:spSize(2)]);                
                hold on;
                if size(ch,2)>1
                    [plotHandle,fillHandle]=plotCI(...
                        mean(EST{1}(ch,:),1),mean(ci{1}(ch,:,:),1),...
                        EEG(1).times-40,colors(di,:),20);
                else
                    [plotHandle,fillHandle]=plotCI(...
                        EST{1}(ch,:),ci{1}(ch,:,:),...
                        EEG(1).times,colors(di,:),20);
                end
                title(sprintf('channel %d (%s)',ch,EEG(1).chanlocs(ch).labels));
                xlabel('Time (ms)');ylabel('Potential (µV)');
                xlim([-100 500]);
                ylim([-1.5 3])
                vline(0,'k')
                hline(0,'k--')
                legend(legends,'Location','Best')

                subplot(spSize(1),spSize(2),[pos,pos+1]);pos=pos+2;
                if size(ch,2)>1
                    [plotHandle,fillHandle]=plotCI(...
                        mean(EST{1}(ch,:),1),mean(ci{1}(ch,:,:),1),...
                        EEG(1).times,colors(di,:),20);
                else
                    [plotHandle,fillHandle]=plotCI(...
                        EST{1}(ch,:),ci{1}(ch,:,:),...
                        EEG(1).times,colors(di,:),20);
                end
                title(plotLabs{di});
                ylim([-2 3])
                xlim([-100 500]);
                vline(0,'k')
                hline(0,'k--')
                if di==1
                    ylabel('Potential (µV)');
                end
                xlabel('Time (ms)');
            else
                
                if epType==2
                    legends={'Averted' '' 'Direct' ''};
                else
                    legends={'Social' '' 'Non-Social' ''};
                end
                
                plotLabs={'Amigo','Extraño','Solo','Hyperscanning'};                                
                
                colors=lines(8);
                adIdx=1:2:size(EEG,2);
                ddIdx=2:2:size(EEG,2);
                for i=1:size(adIdx,2)
                    thisDat{1}{i}=EEG(adIdx(i)).data;
                end
                for i=1:size(ddIdx,2)
                    thisDat{2}{i}=EEG(ddIdx(i)).data;
                end
                
                theseData{1}=concatdata(thisDat{1}); %averted / social
                theseData{2}=concatdata(thisDat{2}); %directed / non-social
                [EST{1},ci{1},p{1}]=limo_pbci(theseData{1},nBoot,pAlpha);
                [EST{2},ci{2},p{2}]=limo_pbci(theseData{2},nBoot,pAlpha);

                subplot(spSize(1),spSize(2),[1:spSize(2)]);
                hold on;
                if size(ch,2)>1
                    [plotHandle,fillHandle]=plotCI(...
                        mean(EST{1}(ch,:),1),mean(ci{1}(ch,:,:),1),...
                        EEG(1).times-40,colors(di,:),20);

                    [plotHandle,fillHandle]=plotCI(...
                        mean(EST{2}(ch,:),1),mean(ci{2}(ch,:,:),1),...
                        EEG(1).times-40,colors(di+4,:),20);
                else
                    [plotHandle,fillHandle]=plotCI(...
                        EST{1}(ch,:),ci{1}(ch,:,:),...
                        EEG(1).times,colors(di,:),20);

                    [plotHandle,fillHandle]=plotCI(...
                        EST{2}(ch,:),ci{2}(ch,:,:),...
                        EEG(1).times,colors(di+4,:),20);
                end
                title(sprintf('channel %d (%s)',ch,EEG(1).chanlocs(ch).labels));
                xlabel('Time (ms)');ylabel('Potential (µV)');
                xlim([-100 500]);
                ylim([-1.5 4.5])
                vline(0,'k')
                hline(0,'k--')
                legend(legends,'Location','Best')

                subplot(spSize(1),spSize(2),[pos,pos+1]);pos=pos+2;
                if size(ch,2)>1
                    [plotHandle,fillHandle]=plotCI(...
                        mean(EST{1}(ch,:),1),mean(ci{1}(ch,:,:),1),...
                        EEG(1).times,colors(di,:),20);

                    [plotHandle,fillHandle]=plotCI(...
                        mean(EST{2}(ch,:),1),mean(ci{2}(ch,:,:),1),...
                        EEG(1).times,colors(di+4,:),20);
                else
                    [plotHandle,fillHandle]=plotCI(...
                        EST{1}(ch,:),ci{1}(ch,:,:),...
                        EEG(1).times,colors(di,:),20);

                    [plotHandle,fillHandle]=plotCI(...
                        EST{2}(ch,:),ci{2}(ch,:,:),...
                        EEG(1).times,colors(di+4,:),20);
                end
                title(plotLabs{di});
                ylim([-2 4.5])
                xlim([-100 500]);
                vline(0,'k')
                hline(0,'k--')
                if di==1
                    ylabel('Potential (µV)');
                end
                xlabel('Time (ms)');
            end
        end
        fprintf(' Done!\n\n');
        SaveAnyFigure(fig.Number,figName,pwd,'png','n',[275 124 1356 893])
        SaveAnyFigure(fig.Number,figName,pwd,'pdf','n',[275 124 1356 893])
    end
end
    % %% do topoplot
    % figure;
    % theseTimes=[-100 0 100 190 300];
    % pos=1;postxt=-0.05;
    % legends={'Amigo','Extraño','Solo','Hyperscanning'};
    % for di=1:3%4
    %     for ti=1:size(theseTimes,2)
    %         timeIx(ti)=dsearchn(EEG(1).times',theseTimes(ti));
    %         if di==1
    %             EEG=EEG_A;
    %         elseif di==2
    %             EEG=EEG_E;
    %         elseif di==3
    %             EEG=EEG_S;
    %         elseif di==4
    %             EEG=EEG_H;
    %         end
    %         for i=1:size(EEG,2)
    %             thisDat{i}=EEG(i).data;
    %         end
    %         theseData=concatdata(thisDat);
    %         dataVector=mean(theseData,3);
    %         dataVector=mean(theseData(:,timeIx(ti)-10:timeIx(ti)+10),2);
    %         subplot(3,10,[pos pos+1]);pos=pos+2;
    %         EEG(1)=pop_chanedit(EEG(1),'load',{'/Users/fjparada/Library/CloudStorage/GoogleDrive-francisco.parada@mail.udp.cl/Other computers/My Mac Pro/EEG_UDD/FONDECYT_ROSSI/ANT32.loc','filetype','autodetect'});
    %         topoplot(dataVector,EEG(1).chanlocs,'maplimits',[-15 15]);
    % 
    %         txt=text(-0.2,0.65,[num2str(theseTimes(ti)),' ms']);
    %         txt.FontSize=17;
    %         % tit=title(sprintf('%d ms'),theseTimes(ti));
    %         % tit.FontSize=20;
    %         if ti==1
    %             txt=text(-1.75,-0.05,legends{di});
    %             txt.FontSize=20;
    %         end
    %     end
    % end
    % colormap(parula)
    % % Define the colors
    % redColor=[1 0 0];% Red color
    % blueColor=[0 0 1];% Blue color
    % whiteColor=[1 1 1];% White color
    % % Define the number of steps in the gradient
    % numSteps=256;  % Adjust as needed
    % % Create the gradient between red and blue
    % gradientColors=[linspace(redColor(1), whiteColor(1), numSteps/2)', ...
    %     linspace(redColor(2), whiteColor(2), numSteps/2)', ...
    %     linspace(redColor(3), whiteColor(3), numSteps/2)';
    %     linspace(whiteColor(1), blueColor(1), numSteps/2)', ...
    %     linspace(whiteColor(2), blueColor(2), numSteps/2)', ...
    %     linspace(whiteColor(3), blueColor(3), numSteps/2)'];
    % colormap(gradientColors)
    % SaveAnyFigure(1,'Topos2',pwd,'png','n',[1 240 1792 777])
    % 
    % %% load data and compute CI
    % figure;
    % nBoot=100;
    % pAlpha=0.05;
    % legends={'Amigo','','Extraño','','Solo','','Hyperscanning'};
    % clear EST ci p theseData
    % for di=1:3%4
    %     if di==1
    %         EEG=EEG_A;
    %     elseif di==2
    %         EEG=EEG_E;
    %     elseif di==3
    %         EEG=EEG_S;
    %     elseif di==4
    %         EEG=EEG_H;
    %     end
    %     for i=1:size(EEG,2)
    %         thisDat{i}=EEG(i).data;
    %     end
    %     theseData=concatdata(thisDat);
    %     [EST(di,:,:,:),ci(di,:,:,:),p(di,:,:,:)]=limo_pbci(theseData,nBoot,pAlpha);
    %     clear theseData
    % end
    % figure;
    % subplot(2,6,[1:6]);
    % hold on;
    % if size(ch,2)>1
    %     [plotHandle,fillHandle]=plotCI(mean(EST(ch,:),1),mean(ci(ch,:,:),1),EEG(1).times-40,colors(di,:),20);
    % else
    %     [plotHandle,fillHandle]=plotCI(EST(ch,:),ci(ch,:,:),EEG(1).times,colors(di,:),20);
    % end
    % %% Figure 1 all ERPs
    % figure;
    % pos=7;ch=32;colors=lines(4);
    % legends={'Amigo','','Extraño','','Solo','','Hyperscanning'};
    % plotLabs={'Amigo','Extraño','Solo','Hyperscanning'};
    % colors1=lines(4);colors2=jet(3);
    % for di=1:3%4
    %     subplot(2,6,[1:6]);
    %     hold on;
    %     if size(ch,2)>1
    %         [plotHandle,fillHandle]=plotCI(squeeze(mean(EST(di,ch,:),2)),...
    %             squeeze(mean(ci(di,ch,:,:),2)),EEG(1).times-40,colors1(di,:),20);
    %     else
    %         [plotHandle,fillHandle]=plotCI(squeeze(EST(di,ch,:)),...
    %             squeeze(ci(di,ch,:,:)),EEG(1).times,colors1(di,:),20);
    %     end
    %     title(sprintf('channel %d (%s)',ch,EEG(1).chanlocs(ch).labels));
    %     xlabel('Time (ms)');ylabel('Potential (µV)');
    %     legend(legends,'Location','Best')
    %     ylim([-2 3])
    %     xlim([-100 500])
    %     vline(0,'k')
    %     hline(0,'k--')
    %     % do tiny topo
    %     thisTime=[200];
    %     % create smaller axes in top right, and plot on it
    %     axes('Position',[0.095 .75 .2 .2])
    %     box on
    %     EEG(1)=pop_chanedit(EEG(1),'load',{'/Users/fjparada/Library/CloudStorage/GoogleDrive-francisco.parada@mail.udp.cl/Other computers/My Mac Pro/EEG_UDD/FONDECYT_ROSSI/ANT32.loc','filetype','autodetect'});
    %     dataVector=mean(mean(EST(:,:,:),1),3)';
    %     topoplot(dataVector,EEG(1).chanlocs,'maplimits','absmax','emarker2',{ch,'o','k',10});
    % 
    %     subplot(2,6,[pos,pos+1]);pos=pos+2;
    %     if size(ch,2)>1
    %         [plotHandle,fillHandle]=plotCI(mean(EST(ch,:),1),mean(ci(ch,:,:),1),EEG(1).times,colors(di,:),20);
    %     else
    %         [plotHandle,fillHandle]=plotCI(squeeze(EST(di,ch,:)),...
    %             squeeze(ci(di,ch,:,:)),EEG(1).times,colors(di,:),20);
    %     end
    %     title(plotLabs{di});
    %     ylim([-2 3])
    %     xlim([-100 500])
    %     vline(0,'k')
    %     hline(0,'k--')
    %     if di==1
    %         ylabel('Potential (µV)');
    %     end
    %     xlabel('Time (ms)');
    % end
    % % Define the colors
    % redColor=[1 0 0];% Red color
    % blueColor=[0 0 1];% Blue color
    % whiteColor=[1 1 1];% White color
    % % Define the number of steps in the gradient
    % numSteps=256;  % Adjust as needed
    % % Create the gradient between red and blue
    % gradientColors=[linspace(redColor(1), whiteColor(1), numSteps/2)', ...
    %     linspace(redColor(2), whiteColor(2), numSteps/2)', ...
    %     linspace(redColor(3), whiteColor(3), numSteps/2)';
    %     linspace(whiteColor(1), blueColor(1), numSteps/2)', ...
    %     linspace(whiteColor(2), blueColor(2), numSteps/2)', ...
    %     linspace(whiteColor(3), blueColor(3), numSteps/2)'];
    % colormap(gradientColors)
    % SaveAnyFigure(gcf,'Fig_MainERPl',pwd,'png','n', [4 1 1130 856])
    % %% Figure 2 ERP differences
    % figure;
    % ch=32;
    % legends={'Amigo','','Extraño','','Amigo vs. Extraño',...
    %     'Amigo','','Solo','','Amigo vs. Solo',...
    %     'Extraño','','Solo','','Extraño vs. Solo','','Hyperscanning'};
    % plotLabs={'Amigo vs. Extraño','Amigo vs. Solo','Extraño vs. Solo','Hyperscanning'};
    % colors1=lines(4);colors2=lines(12);
    % subplot(1,3,1);
    % if size(ch,2)>1
    %     [plotHandle,fillHandle]=...
    %         plotCI(mean(EST(ch,:),1),mean(ci(ch,:,:),1),EEG(1).times,colors(di,:),20);
    % else
    %     hold on
    %     [plotHandle,fillHandle]=plotCI(squeeze(EST(1,ch,:)),...
    %         squeeze(ci(1,ch,:,:)),EEG(1).times,colors1(1,:),20);
    %     hold on
    %     [plotHandle,fillHandle]=plotCI(squeeze(EST(2,ch,:)),...
    %         squeeze(ci(2,ch,:,:)),EEG(1).times,colors1(2,:),20);
    %     hold on
    %     [plotHandle,fillHandle]=plotCI(squeeze(EST(1,ch,:))-squeeze(EST(2,ch,:)),...
    %         squeeze(ci(1,ch,:,:))-squeeze(ci(2,ch,:,:)),EEG(1).times,colors2(4,:),20);
    % end
    % title(plotLabs{1});
    % ylim([-2 3])
    % xlim([-100 500])
    % vline(0,'k')
    % hline(0,'k--')
    % ylabel('Potential (µV)');
    % xlabel('Time (ms)');
    % legend(legends{1:5},'Location','Best')
    % 
    % % do tiny topo
    % thisTime=[200];
    % % create smaller axes in top right, and plot on it
    % axes('Position',[-0.01 .65 .35 .35])
    % box on
    % EEG(1)=pop_chanedit(EEG(1),'load',{'/Users/fjparada/Library/CloudStorage/GoogleDrive-francisco.parada@mail.udp.cl/Other computers/My Mac Pro/EEG_UDD/FONDECYT_ROSSI/ANT32.loc','filetype','autodetect'});
    % dataVector=mean(mean(EST(:,:,:),1),3)';
    % topoplot(dataVector,EEG(1).chanlocs,'maplimits','absmax','emarker2',{ch,'o','k',10});
    % 
    % 
    % subplot(1,3,2);
    % if size(ch,2)>1
    %     [plotHandle,fillHandle]=...
    %         plotCI(mean(EST(ch,:),1),mean(ci(ch,:,:),1),EEG(1).times,colors(di,:),20);
    % else
    %     hold on
    %     [plotHandle,fillHandle]=plotCI(squeeze(EST(1,ch,:)),...
    %         squeeze(ci(1,ch,:,:)),EEG(1).times,colors1(1,:),20);
    %     hold on
    %     [plotHandle,fillHandle]=plotCI(squeeze(EST(3,ch,:)),...
    %         squeeze(ci(2,ch,:,:)),EEG(1).times,colors1(3,:),20);
    %     hold on
    %     [plotHandle,fillHandle]=plotCI(squeeze(EST(1,ch,:))-squeeze(EST(3,ch,:)),...
    %         squeeze(ci(1,ch,:,:))-squeeze(ci(3,ch,:,:)),EEG(1).times,colors2(5,:),20);
    % end
    % title(plotLabs{2});
    % ylim([-2 3])
    % xlim([-100 500])
    % vline(0,'k')
    % hline(0,'k--')
    % ylabel('Potential (µV)');
    % xlabel('Time (ms)');
    % legend(legends{6:10},'Location','Best')
    % 
    % 
    % subplot(1,3,3);
    % if size(ch,2)>1
    %     [plotHandle,fillHandle]=...
    %         plotCI(mean(EST(ch,:),1),mean(ci(ch,:,:),1),EEG(1).times,colors(di,:),20);
    % else
    %     hold on
    %     [plotHandle,fillHandle]=plotCI(squeeze(EST(2,ch,:)),...
    %         squeeze(ci(1,ch,:,:)),EEG(1).times,colors1(2,:),20);
    %     hold on
    %     [plotHandle,fillHandle]=plotCI(squeeze(EST(3,ch,:)),...
    %         squeeze(ci(2,ch,:,:)),EEG(1).times,colors1(3,:),20);
    %     hold on
    %     [plotHandle,fillHandle]=plotCI(squeeze(EST(2,ch,:))-squeeze(EST(3,ch,:)),...
    %         squeeze(ci(2,ch,:,:))-squeeze(ci(3,ch,:,:)),EEG(1).times,colors2(7,:),20);
    % end
    % title(plotLabs{3});
    % ylim([-2 3])
    % xlim([-100 500])
    % vline(0,'k')
    % hline(0,'k--')
    % ylabel('Potential (µV)');
    % xlabel('Time (ms)');
    % legend(legends{11:15},'Location','Best')
    % 
    % % Define the colors
    % redColor=[1 0 0];% Red color
    % blueColor=[0 0 1];% Blue color
    % whiteColor=[1 1 1];% White color
    % % Define the number of steps in the gradient
    % numSteps=256;  % Adjust as needed
    % % Create the gradient between red and blue
    % gradientColors=[linspace(redColor(1), whiteColor(1), numSteps/2)', ...
    %     linspace(redColor(2), whiteColor(2), numSteps/2)', ...
    %     linspace(redColor(3), whiteColor(3), numSteps/2)';
    %     linspace(whiteColor(1), blueColor(1), numSteps/2)', ...
    %     linspace(whiteColor(2), blueColor(2), numSteps/2)', ...
    %     linspace(whiteColor(3), blueColor(3), numSteps/2)'];
    % colormap(gradientColors)
    % SaveAnyFigure(gcf,'Fig_DifERPl',pwd,'png','n',[1 546 1792 471])
    % %%
    % 
    % 
    % subplot(1,3,2);
    % if size(ch,2)>1
    %     [plotHandle,fillHandle]=...
    %         plotCI(mean(EST(ch,:),1),mean(ci(ch,:,:),1),EEG(1).times,colors(di,:),20);
    % else
    %     hold on
    %     [plotHandle,fillHandle]=plotCI(squeeze(EST(1,ch,:)),...
    %         squeeze(ci(1,ch,:,:)),EEG(1).times,colors1(1,:),20);
    %     hold on
    %     [plotHandle,fillHandle]=plotCI(squeeze(EST(2,ch,:)),...
    %         squeeze(ci(2,ch,:,:)),EEG(1).times,colors1(2,:),20);
    %     hold on
    %     [plotHandle,fillHandle]=plotCI(squeeze(EST(1,ch,:))-squeeze(EST(2,ch,:)),...
    %         squeeze(ci(1,ch,:,:))-squeeze(ci(2,ch,:,:)),EEG(1).times,colors2(1,:),20);
    % end
    % title(plotLabs{di});
    % ylim([-2 3])
    % xlim([-100 500])
    % vline(0,'k')
    % hline(0,'k--')
    % if di==1
    %     ylabel('Potential (µV)');
    % end
    % xlabel('Time (ms)');
    % 
    % 
    % 
    % % do tiny topo
    % thisTime=[200];
    % % create smaller axes in top right, and plot on it
    % axes('Position',[0.095 .75 .2 .2])
    % box on
    % EEG(1)=pop_chanedit(EEG(1),'load',{'/Users/fjparada/Library/CloudStorage/GoogleDrive-francisco.parada@mail.udp.cl/Other computers/My Mac Pro/EEG_UDD/FONDECYT_ROSSI/ANT32.loc','filetype','autodetect'});
    % dataVector=mean(mean(EST(:,:,:),1),3)';
    % topoplot(dataVector,EEG(1).chanlocs,'maplimits','absmax','emarker2',{ch,'o','k',10});
    % colormap()
    % 
    % 
    % % Define the colors
    % redColor=[1 0 0];% Red color
    % blueColor=[0 0 1];% Blue color
    % whiteColor=[1 1 1];% White color
    % % Define the number of steps in the gradient
    % numSteps=256;  % Adjust as needed
    % % Create the gradient between red and blue
    % gradientColors=[linspace(redColor(1), whiteColor(1), numSteps/2)', ...
    %     linspace(redColor(2), whiteColor(2), numSteps/2)', ...
    %     linspace(redColor(3), whiteColor(3), numSteps/2)';
    %     linspace(whiteColor(1), blueColor(1), numSteps/2)', ...
    %     linspace(whiteColor(2), blueColor(2), numSteps/2)', ...
    %     linspace(whiteColor(3), blueColor(3), numSteps/2)'];
    % colormap(gradientColors)
    % SaveAnyFigure(gcf,'Fig_MainERPl',pwd,'png','n', [4 1 1130 856])























