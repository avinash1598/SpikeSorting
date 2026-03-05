function [CovMatrix, CorrMatrix] = cov_missing_data(responseMatrix, sampleSizeThreshold)


[numConditions, numUnits]   = size(responseMatrix);

% % mean for each unit (column vector)
% unit_mean       = nanmean(responseMatrix, 1);
% 
% % centered matrix, M
% M               = responseMatrix - unit_mean;
M               = responseMatrix;

% transpose
MT              = M';

% put each covariance into the covariance matrix, C
CovMatrix               =  nan(numUnits, numUnits);
CorrMatrix              = nan(size(CovMatrix));
%CovMatrixZeros          = zeros(numUnits, numUnits); % this will be used for calculating correlations
% iterate thru rows
for i = 1:size(MT, 1)
    
    % row vector
    row             = MT(i,:);
    
    % index of real entries (ignore missing data)
    row_valid_index = ~isnan(row);
    
    % iterate thru columns
    for j = 1:size(M, 2)
       
        col             = M(:,j);
        col_valid_index = ~isnan(col);
        
        % no. of valid samples
        valid_entries   = row_valid_index & reshape(col_valid_index, size(row_valid_index)) ;
        numSamples      = sum(valid_entries);
        
        if(numSamples > sampleSizeThreshold)
            CovMatrix(i,j)          = row(valid_entries) * col(valid_entries);
            
            coefficients            = corrcoef(row(valid_entries), col(valid_entries)');
            CorrMatrix(i,j)         = coefficients(1,2);
%             row(~row_valid_index)   = 0;
%             col(~col_valid_index)   = 0;
%             
%             CovMatrix(i,j)          = row * col;
%             %CovMatrixZeros(i,j)     = CovMatrix(i,j);
%             CorrMatrix
        end
    end
    
end

% normalize covariance matrix
CovMatrix   = CovMatrix ./ (numConditions - 1);

% CovMatrixZeros = CovMatrix;
% CovMatrixZeros(isnan(CovMatrixZeros)) = 0;
% 
% % correlation is covariance normalized by S.D.
% diagInvSD   = diag(sqrt(diag(1./CovMatrix)));
% %CorrMatrix  = diagInvSD * CovMatrix * diagInvSD;
% CorrMatrix  = diagInvSD * CovMatrixZeros * diagInvSD;
% CorrMatrix(CorrMatrix==0) = nan;
