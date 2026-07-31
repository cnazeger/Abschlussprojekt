
%% Create condition matfiles
% Write a script that creates condition .mat files for each run of each
% subject. These files should contain 3 cell matrices called 
% 'names', 'onsets', 'durations'. 
%
% 'Names' should contain the names of each experimental condition 
% (as strings / character arrays).
% 'Onsets' should contain the onset times for the trials of each
% experimental condition in different columns (1 column per experimental
% condition as specified in 'names'). 
% 'Durations' should contain the durations for the trials of each
% experimental condition (analogous to onsets). 
%
% These pieces of information can be found in the *_events.tsv file for 
% each run of each subject, which are located in the 'func' folder of 
% the respective subject.


%% Clear the workspace
clear all
close all

%% Setup
root_dir = 'C:\Users\ti75iriz\Documents\fMRI_Course\Data\ds000117\data'; %%% define path to your root folder

subj_dirs = dir([root_dir '/sub-*'])

n_runs = 9;

outdir = 'C:\Users\ti75iriz\Documents\fMRI_Course\Data\ds000117\derivatives\condition_matfiles';

%% Create condition matfiles for each run of each subject

%%% Loop across all subject folders
for iSubject = 1:numel(subj_dirs)
    
    %%% define path to 'func' folder of current subject
    curr_subj = subj_dirs(iSubject);
    curr_subj_name = curr_subj.name
    curr_subj_dir = [curr_subj.folder '/' curr_subj.name];

    curr_func_folder = [curr_subj_dir '/func'];

    %%% Loop across all runs (of current subject) 
    for iRun = 1:n_runs 
       
        %%% define path to *events.tsv file for current run (of current subject)
        event_file = dir([curr_func_folder '/*run-0' num2str(iRun) '_events.tsv']);
        
        event_file_path = [event_file.folder '/' event_file.name];

        %%% get current run number (Tip: use regexp)
        curr_event_fn = event_file.name;
        run_idx = regexp(curr_event_fn, 'run-');
        run_num = curr_event_fn(run_idx+4:run_idx+5);
        
        %%% Import events.tsv as table 
        %%% Hint: use Home -> Import Data (show all file types) and 
        %%% Import Selection -> Generate Script
        opts = delimitedTextImportOptions("NumVariables", 8);

        % Specify range and delimiter
        opts.DataLines = [2, Inf];
        opts.Delimiter = "\t";
        
        % Specify column names and types
        opts.VariableNames = ["onset", "duration", "circle_duration", "stim_type", "trigger", "button_pushed", "response_time", "stim_file"];
        opts.VariableTypes = ["double", "double", "double", "categorical", "double", "double", "double", "categorical"];
        
        % Specify file level properties
        opts.ExtraColumnsRule = "ignore";
        opts.EmptyLineRule = "read";
        
        % Specify variable properties
        opts = setvaropts(opts, ["stim_type", "stim_file"], "EmptyFieldRule", "auto");
        
        % Import the data
        events = readtable(event_file_path, opts);
        
        % Clear temporary variables
        clear opts
        
        %% Get names, onsets & durations for all conditions
        
        % create empty cell matrices "names", "onsets", "durations"
        names = {};
        onsets = {};
        durations = {};
        
        %%% Loop over each condition (and save name, onsets, durations)
        %%% Hint: one simple solution could be to define a cell array of
        %%% your condition names (as in column 'stim_type') and iterate
        %%% over these names
        conds = {'FAMOUS'; 'UNFAMILIAR'; 'SCRAMBLED'};
        %conds = unique(events.stim_type); % Alternative solution, but problematic here: we don't want n/a

        for iCond = 1:numel(conds)
            
            %%% get current condition name
            curr_cond = conds{iCond};
            
            %%% get all table rows for current condition
            rows_curr_cond = find(events.stim_type == curr_cond);
            
            %%% get onsets (for current condition)
            curr_onsets = events.onset(rows_curr_cond);
            
            %%% get durations (for current condition)
            curr_durations = events.duration(rows_curr_cond);
            
            %%% store data in cell matrices "names", "onsets", "durations"
            names(iCond) = {curr_cond};
            onsets(iCond) = {curr_onsets};
            durations(iCond) = {curr_durations};
            
        end
        
        %%% save matrices "names", "onsets", "durations" in .mat file 
        %%% (chose a reasonable output folder and a reasonable file name 
        %%% like 'sub-01_run-01.mat')
        save([outdir '/' curr_subj_name '_run-' run_num '.mat'], ...
            'names', 'onsets', 'durations')
    end
end