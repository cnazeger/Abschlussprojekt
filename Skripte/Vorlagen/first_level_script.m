%% Clear the workspace
clear all
close all

%% SPM setup
spm_path = '/Users/pkuhnke/Library/CloudStorage/Dropbox/Public/fMRI_Datasets/spm25/spm'; %%% define path to your SPM25 folder
addpath(spm_path)
spm fmri

%% Setup
root_dir = '/Users/pkuhnke/Library/CloudStorage/Dropbox/Public/fMRI_Datasets/ds000117_sub-01_preprocessed/data'; %%% define path to your root folder

subj_dirs = dir([root_dir filesep 'sub-*']);

first_level_dir = '/Users/pkuhnke/Library/CloudStorage/Dropbox/Public/fMRI_Datasets/ds000117_sub-01_preprocessed/derivatives/first_level/sub-01';

TR = 2;
microtime_resolution = 33;
microtime_onset = 17;

condition_matfiles_dir = '/Users/pkuhnke/Library/CloudStorage/Dropbox/Public/fMRI_Datasets/ds000117_sub-01_preprocessed/derivatives/condition_matfiles';

%% For each subject, run their first-level analysis

%%% Loop across all subject folders
for iSubject = 1:numel(subj_dirs)

    %%% define path to folder of current subject
    curr_subj = subj_dirs(iSubject);
    curr_subj_name = curr_subj.name
    curr_subj_dir = [curr_subj.folder filesep curr_subj.name];
    
    %%% define path of output folder (where the first-level results for the
    %%% current subject should be stored)
    curr_outdir = [first_level_dir filesep curr_subj_name];
    mkdir(curr_outdir)
    
    %% fMRI model specification
    clear matlabbatch
    
    %%% exchange this path by first-level output folder of current subject (using a variable)
    matlabbatch{1}.spm.stats.fmri_spec.dir = {curr_outdir};
    matlabbatch{1}.spm.stats.fmri_spec.timing.units = 'secs';
    matlabbatch{1}.spm.stats.fmri_spec.timing.RT = TR; %%% define repetition time (TR) (ideally with a variable)
    matlabbatch{1}.spm.stats.fmri_spec.timing.fmri_t = microtime_resolution; %%% define microtime resolution (ideally with a variable)
    matlabbatch{1}.spm.stats.fmri_spec.timing.fmri_t0 = microtime_onset; %%% define microtime onset (ideally with a variable)
    
    %%% get preprocessed fMRI runs (use dir function to get all swau*bold.nii or swu*bold.nii files)
    curr_func_folder = [curr_subj_dir filesep 'func'];
    func_images = dir([curr_func_folder filesep 'swau*bold.nii']);
    
    %% For each run, specify the design
    %%% Loop across all runs
    for iRun = 1:numel(func_images)
        
        %%% define path to preprocessed nii for current run
        curr_func_image = func_images(iRun)
        curr_func_image_path = [curr_func_image.folder filesep curr_func_image.name];

        %%% get current run number (Tip: use regexp)
        curr_func_image_fn = curr_func_image.name;
        run_idx = regexp(curr_func_image_fn, 'run-');
        run_num = curr_func_image_fn(run_idx+4:run_idx+5);
        
        % load nifti & get number of volumes
        func_vols = spm_vol(curr_func_image_path);
        
        % define cell array of functional images
        func_struct = cell(numel(func_vols),1);
        for iVol = 1:numel(func_vols)
            func_struct(iVol) = {[curr_func_image_path ',' num2str(iVol)]};
        end
        
        %%% define path to conditions .mat file (for current run of current
        %%% subject)
        cond_matfile = dir([condition_matfiles_dir filesep ...
            curr_subj_name '_run-' run_num '.mat'])
        cond_matfile_path = [cond_matfile.folder filesep cond_matfile.name];
        
        %%% define path to nuisance regressors file (rp*_bold.txt) for
        %%% current run of current subject
        nuisance_file = dir([curr_func_folder filesep 'rp*run-' run_num '_bold.txt']);
        nuisance_file_path = [nuisance_file.folder filesep nuisance_file.name];
        
        %% Define matlabbatch for current run
        
        %%% replace these scans by our cell array 'func_struct'
        matlabbatch{1}.spm.stats.fmri_spec.sess(iRun).scans = func_struct; 
                                               
        matlabbatch{1}.spm.stats.fmri_spec.sess(iRun).cond = struct('name', {}, 'onset', {}, 'duration', {}, 'tmod', {}, 'pmod', {}, 'orth', {});
        
        %%% replace this path by current condition .mat file (using a variable)
        matlabbatch{1}.spm.stats.fmri_spec.sess(iRun).multi = {cond_matfile_path};
        
        matlabbatch{1}.spm.stats.fmri_spec.sess(iRun).regress = struct('name', {}, 'val', {});
        
        %%% replace this path by current nuisance regressors file (using a variable)
        matlabbatch{1}.spm.stats.fmri_spec.sess(iRun).multi_reg = {nuisance_file_path};
        
        matlabbatch{1}.spm.stats.fmri_spec.sess(iRun).hpf = 128;
        
    end

    %% Define the rest of the batch
    matlabbatch{1}.spm.stats.fmri_spec.fact = struct('name', {}, 'levels', {});
    matlabbatch{1}.spm.stats.fmri_spec.bases.hrf.derivs = [0 0];
    matlabbatch{1}.spm.stats.fmri_spec.volt = 1;
    matlabbatch{1}.spm.stats.fmri_spec.global = 'None';
    matlabbatch{1}.spm.stats.fmri_spec.mthresh = 0.1;
    matlabbatch{1}.spm.stats.fmri_spec.mask = {''};
    matlabbatch{1}.spm.stats.fmri_spec.cvi = 'AR(1)';
    
    %% Model estimation
    matlabbatch{2}.spm.stats.fmri_est.spmmat(1) = cfg_dep('fMRI model specification: SPM.mat File', substruct('.','val', '{}',{1}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','spmmat'));
    matlabbatch{2}.spm.stats.fmri_est.write_residuals = 0;
    matlabbatch{2}.spm.stats.fmri_est.method.Classical = 1;
    
    %% Contrast manager
    matlabbatch{3}.spm.stats.con.spmmat(1) = cfg_dep('Model estimation: SPM.mat File', substruct('.','val', '{}',{2}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','spmmat'));
    
    %%% Define your contrasts here!
    matlabbatch{3}.spm.stats.con.consess{1}.tcon.name = 'Real > Scrambled Faces';
    matlabbatch{3}.spm.stats.con.consess{1}.tcon.weights = [0.5 0.5 -1];
    matlabbatch{3}.spm.stats.con.consess{1}.tcon.sessrep = 'replsc';
    
    matlabbatch{3}.spm.stats.con.consess{2}.tcon.name = 'Famous > Unfamiliar Faces';
    matlabbatch{3}.spm.stats.con.consess{2}.tcon.weights = [1 -1 0];
    matlabbatch{3}.spm.stats.con.consess{2}.tcon.sessrep = 'replsc';
    
    matlabbatch{3}.spm.stats.con.consess{3}.tcon.name = 'Scrambled Faces > Rest';
    matlabbatch{3}.spm.stats.con.consess{3}.tcon.weights = [0 0 1];
    matlabbatch{3}.spm.stats.con.consess{3}.tcon.sessrep = 'replsc';
    
    matlabbatch{3}.spm.stats.con.consess{4}.tcon.name = 'Real Faces > Rest';
    matlabbatch{3}.spm.stats.con.consess{4}.tcon.weights = [0.5 0.5 0];
    matlabbatch{3}.spm.stats.con.consess{4}.tcon.sessrep = 'replsc';

    matlabbatch{3}.spm.stats.con.delete = 1; % delete previously defined contrasts (if there are any)
    
    %% Results report
    % (leave this out if you don't want to see the results for each subject)
    matlabbatch{4}.spm.stats.results.spmmat(1) = cfg_dep('Contrast Manager: SPM.mat File', substruct('.','val', '{}',{3}, '.','val', '{}',{1}, '.','val', '{}',{1}), substruct('.','spmmat'));
    matlabbatch{4}.spm.stats.results.conspec.titlestr = '';
    matlabbatch{4}.spm.stats.results.conspec.contrasts = Inf; % which contrasts to show ('Inf' shows all)
    matlabbatch{4}.spm.stats.results.conspec.threshdesc = 'none';
    matlabbatch{4}.spm.stats.results.conspec.thresh = 0.001; % voxel-wise threshold
    matlabbatch{4}.spm.stats.results.conspec.extent = 10; % cluster extent threshold
    matlabbatch{4}.spm.stats.results.conspec.conjunction = 1;
    matlabbatch{4}.spm.stats.results.conspec.mask.none = 1;
    matlabbatch{4}.spm.stats.results.units = 1;
    matlabbatch{4}.spm.stats.results.export = cell(1, 0);

    %% Run the batch
    spm_jobman('run',matlabbatch)
    
end