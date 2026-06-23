##Segmentation Analysis Assignment 1##

##Loading Packages and setting the seed
install.packages("MASS")
library(MASS)
library(readxl)
library(dplyr)
library(tidyverse)
library(caret)
install.packages("factoextra")
library(factoextra)
install.packages("stats")
library(stats)
library(ggfortify)
install.packages("ggfortify")
library(factoextra)
install.packages("factoextra")
library(cluster)
install.packages("cluster")
install.packages("readr")
library(readr)
set.seed(40425730)

##Imporing the dataset
dataset <- read.csv("Downloads/Assignment1-data (1).csv") ##Read in Assignment 1 Data file
class(dataset)

##Preparing Data for Heirarchal Clustering 
##Removing all Invoices that have been Cancelled 
dataset <- dataset[!grepl("^C", dataset$InvoiceNo), ]

##Convert InvoiceNo to Numeric so it can be made a base variable  
dataset$InvoiceNo <- as.numeric(dataset$InvoiceNo)  

summary(dataset$CustomerID)

##Generating New customer IDs which remain same if invoiceID is same 
dataset <- dataset %>%
  mutate(
    ##Create a rank for each unique InvoiceNo
    InvoiceRank = as.numeric(factor(InvoiceNo, levels = unique(InvoiceNo)))) %>%
  mutate(CustomerID = if_else(is.na(CustomerID),
                              20000 + InvoiceRank, ##This ensures a unique, increasing number for each InvoiceNo
                              CustomerID)) %>%
  select(-InvoiceRank) ##Remove the helper column

##Verifying no NA values left in CustomerID
sum(is.na(dataset$CustomerID))

summary(dataset$CustomerID)

##Fixing the Customer demographic redundancy issues

##We first find the original observation for each CustomerID
orig_observation <- dataset %>%
  group_by(CustomerID) %>%
  slice(1) %>%
  select(CustomerID, ZipCode, Married, Age, Income, Work, Edcation) %>%
  ungroup()

##Then, we update the original dataframe by joining it with the original observation
dataset <- dataset %>%
  left_join(orig_observation, by = "CustomerID", suffix = c("", ".orig")) %>%
  mutate(
    ZipCode = ZipCode.orig,
    Married = Married.orig,
    Age = Age.orig,
    Income = Income.orig,
    Work = Work.orig,
    Edcation = Edcation.orig
  ) %>%
  select(-ends_with(".orig"))  #Removing the base observation columns after updating

##Exporting to excel to check redundancy has been solved
write_csv(dataset,"my_data.csv")
getwd()

##Running hierarchical clustering with bases variables
#Method = Complete
seg_hclust <- hclust(dist(scale(cbind(dataset$Quantity,dataset$UnitPrice, dataset$ReturnRate))), method="complete")

#Method = Average
seg_hclust <- hclust(dist(scale(cbind(dataset$Quantity,dataset$UnitPrice, dataset$ReturnRate))), method="average")

#Method = Centroid
seg_hclust <- hclust(dist(scale(cbind(dataset$Quantity,dataset$UnitPrice, dataset$ReturnRate))), method="centroid")

#Method = Single
seg_hclust <- hclust(dist(scale(cbind(dataset$Quantity,dataset$UnitPrice, dataset$ReturnRate))), method="single")


##Elbow plot for first 10 segments
x <- c(1:10)
sort_height <- sort(seg_hclust$height,decreasing=TRUE)
y <- sort_height[1:10]
plot(x,y); lines(x,y,col="pink")

##Run k-means with 6 segments
seg_kmeans <- kmeans(x = data.frame(dataset$Quantity,dataset$UnitPrice, dataset$ReturnRate), 6, nstart = 20)
seg_kmeans <- kmeans(x = data.frame(dataset$Quantity,dataset$UnitPrice, dataset$ReturnRate), 6, nstart = 30)
seg_kmeans <- kmeans(x = data.frame(dataset$Quantity,dataset$UnitPrice, dataset$ReturnRate), 6, nstart = 40)
seg_kmeans <- kmeans(x = data.frame(dataset$Quantity,dataset$UnitPrice, dataset$ReturnRate), 6, nstart = 50)
seg_kmeans <- kmeans(x = data.frame(dataset$Quantity,dataset$UnitPrice, dataset$ReturnRate), 6)

seg_kmeans


##Add segment number back to original data
segment = seg_kmeans$cluster
segmentation_result <- cbind(dataset, segment)

##Export data to a CSV file
write_csv(segmentation_result,"result.csv") 


##Profiling with LDA##


##Partitioning the data to ensure model robustness

##Read in Segment Data and Classification Data 
seg <- read.csv(file.choose("result.csv")) ##Choose result.csv file
class <- read.csv(file.choose("my_data.csv")) ##Choose my_data.csv file

##Run Discriminant Analysis
fit <- lda(segment ~ Married + Age + Income + Work + Edcation , data = seg)
fit ##print the summary statistics of your discriminant analysis

##Checking which Discriminant Functions are Significant
ldaPred <- predict(fit, seg)
ld <- ldaPred$x
anova(lm(ld[,1] ~ seg$segment))
anova(lm(ld[,2] ~ seg$segment))
anova(lm(ld[,3] ~ seg$segment))
anova(lm(ld[,4] ~ seg$segment))
anova(lm(ld[,5] ~ seg$segment))


##Checking if Disciminant Model Fit
pred.seg <- predict(fit)$class
tseg <- table(seg$segment, pred.seg)
tseg #printing table
sum(diag(tseg))/nrow(seg) #printing percent correct

##Running Classification Using Discriminant Function
pred.class <- predict(fit, class)$class
tclass <- table(pred.class)
tclass #printing table

##Adding the Predicted Segment to Classification Data
class.seg <- cbind(class, pred.class)
write_csv(segmentation_result,"classification_pred.csv")  ##Naming the file classification_pred.csv



###############
# RFM Analyis #
###############

rfm <- read.csv(file.choose("my_data.csv")) ## Choose my_data.csv file

## Preparing data for RFM Analysis  

#Calculating Recency 
# Convert 'InvoiceDate' to Date format
rfm$InvoiceDate <- as.Date(rfm$InvoiceDate)
latest_date <- max(rfm$InvoiceDate) 
rfm$Recency <- as.numeric(latest_date - rfm$InvoiceDate)

#Calculating Frequency
rfm <- rfm %>%
  group_by(StockCode) %>%
  mutate(Frequency = n())
rfm$Frequency <- as.numeric(rfm$Frequency)


# Calculating Monetary 
rfm$Monetary <- as.numeric((rfm$Quantity)*(rfm$UnitPrice))

# View and Validate rfm 
view(rfm)


## How many levels for each
groups <- 6 ## This will use sextiles to sort and give 216 total groups

## Run RFM Analysis with Independent Sort
rfm$recency_score_indep <- ntile(rfm$Recency, groups)
rfm$frequency_score_indep <- ntile(rfm$Frequency, groups)
rfm$monetary_score_indep <- ntile(rfm$Monetary, groups)
rfm$rfm_score_indep <- paste(rfm$recency_score_indep*100 + rfm$frequency_score_indep*10 + rfm$monetary_score_indep)


## Export RFM Results
write_csv(rfm,"rfm_result.csv")  ## Name file rfm_result.csv

## Segmentation with RFM

rfmseg <- read.csv(file.choose("rfm_result.csv"))

rfmseg_hclust <- hclust(dist(scale(cbind(rfmseg$Recency, rfmseg$Frequency, rfmseg$Monetary))), method="complete")

x <- c(1:15)
sort_height <- sort(rfmseg_hclust$height,decreasing=TRUE)
y <- sort_height[1:15]
plot(x,y); lines(x,y,col="pink")

rfmseg_kmeans <- kmeans(x = data.frame(rfmseg$Recency, rfmseg$Frequency, rfmseg$Monetary), 4)

rfmseg_kmeans
